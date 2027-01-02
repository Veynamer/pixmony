import { test } from 'node:test';
import assert from 'node:assert/strict';
import * as fs from 'node:fs';
import { mkdtemp, readFile, writeFile, rm, readdir } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

// 直接执行原图传输实现，模拟网络事件并使用真实临时文件覆盖失败和取消路径。
async function fixture(t) {
  const directory = await mkdtemp(join(tmpdir(), 'pixmony-original-test-'));
  const requests = [];
  const handles = new Set();
  let writeError = false;
  const platform = {
    SettingsStore: { shared: { text: (_key, fallback) => fallback, proxy: () => true, bool: (_key, fallback) => fallback } },
    fileIo: {
      OpenMode: { CREATE: fs.constants.O_CREAT, READ_WRITE: fs.constants.O_RDWR, TRUNC: fs.constants.O_TRUNC },
      openSync: (path, flags) => {
        const file = { fd: fs.openSync(path, flags) };
        handles.add(file.fd);
        return file;
      },
      writeSync: (fd, data) => {
        if (writeError) throw new Error('DISK_FULL');
        return fs.writeSync(fd, Buffer.from(data), 0, Math.min(data.byteLength, 3));
      },
      closeSync: (file) => { fs.closeSync(file.fd); handles.delete(file.fd); },
      unlinkSync: fs.unlinkSync
    },
    http: {
      RequestMethod: { GET: 'GET' },
      createHttp: () => {
        const callbacks = new Map();
        let resolve, reject;
        const response = new Promise((yes, no) => { resolve = yes; reject = no; });
        const request = {
          destroyed: false,
          on: (event, callback) => callbacks.set(event, callback),
          off: (event) => callbacks.delete(event),
          destroy: () => { request.destroyed = true; },
          requestInStream: () => response,
          emit: (event, data) => callbacks.get(event)?.(data),
          resolve, reject
        };
        requests.push(request);
        return request;
      }
    }
  };
  const key = 'pixmonyPlatform' + directory.split('/').at(-1).replaceAll('-', '');
  globalThis[key] = platform;
  const source = (await readFile(new URL('../entry/src/main/ets/services/OriginalFile.ets', import.meta.url), 'utf8'))
    .replace(/^import .*;\n/gm, '');
  const modulePath = join(directory, 'OriginalFile.ts');
  await writeFile(modulePath, 'const { http, fileIo, SettingsStore } = globalThis[' + JSON.stringify(key) + '];\n' + source);
  const { OriginalFile } = await import(pathToFileURL(modulePath).href);
  t.after(async () => {
    assert.equal(handles.size, 0, 'every file descriptor must close');
    assert(requests.every((request) => request.destroyed), 'every HTTP request must close');
    delete globalThis[key];
    await rm(directory, { recursive: true, force: true });
  });
  return {
    transfer: new OriginalFile(), requests, directory,
    files: async () => (await readdir(directory)).filter((name) => name !== 'OriginalFile.ts'),
    failWrites: () => { writeError = true; }
  };
}
const url = 'https://i.pximg.net/img-original/page.png';
const chunk = (text) => Uint8Array.from(Buffer.from(text)).buffer;

async function complete(request, text = 'original image bytes') {
  request.emit('dataReceive', chunk(text));
  request.emit('dataEnd');
  request.resolve(200);
}

test('original waits for body completion and handles partial file writes', async (t) => {
  const f = await fixture(t);
  let finished = false;
  const pending = f.transfer.fetch(f.directory, url).then((path) => { finished = true; return path; });
  const req = f.requests[0];
  req.resolve(200);
  await new Promise((resolve) => setImmediate(resolve));
  assert.equal(finished, false);
  req.emit('dataReceive', chunk('first chunk '));
  req.emit('dataReceive', chunk('second chunk'));
  req.emit('dataEnd');
  const path = await pending;
  assert.equal(await readFile(path, 'utf8'), 'first chunk second chunk');
});

test('HTTP, transport and disk failures remove incomplete originals', async (t) => {
  for (const failure of ['http', 'network', 'disk']) {
    await t.test(failure, async (t) => {
      const f = await fixture(t);
      if (failure === 'disk') f.failWrites();
      const pending = f.transfer.fetch(f.directory, url);
      const req = f.requests[0];
      req.emit('dataReceive', chunk('partial'));
      if (failure === 'http') req.resolve(403);
      else if (failure === 'network') req.reject(new Error('PARTIAL_TRANSFER'));
      await assert.rejects(pending);
      assert.deepEqual(await f.files(), []);
    });
  }
});

test('cancel settles immediately and a late old response cannot corrupt retry', async (t) => {
  const f = await fixture(t);
  const old = f.transfer.fetch(f.directory, url);
  const oldRequest = f.requests[0];
  oldRequest.emit('dataReceive', chunk('old partial'));
  f.transfer.cancel();
  const next = f.transfer.fetch(f.directory, url);
  await assert.rejects(old, /CANCELLED/);
  oldRequest.emit('dataReceive', chunk('stale bytes'));
  oldRequest.resolve(200);
  await complete(f.requests[1], 'new original');
  const path = await next;
  assert.equal(await readFile(path, 'utf8'), 'new original');
  assert.equal((await f.files()).length, 1);
});

test('a truncated response with a declared length is never accepted as an original', async t => {
  const f = await fixture(t); const pending = f.transfer.fetch(f.directory, url);
  f.requests[0].emit('headersReceive', { 'Content-Length': '1000' });
  await complete(f.requests[0], 'partial bytes');
  await assert.rejects(pending, /IMAGE_HTTP_ERROR/); assert.deepEqual(await f.files(), []);
});
