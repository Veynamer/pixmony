import { test } from 'node:test';
import assert from 'node:assert/strict';
import * as fs from 'node:fs';
import * as io from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { setTimeout } from 'node:timers/promises';

// 执行实际队列，使用真实文件覆盖执行限流、取消重试和目标提交失败。
async function fixture(t, options = {}) {
  const directory = await io.mkdtemp(join(tmpdir(), 'pixmony-queue-'));
  const output = join(directory, 'output'); await io.mkdir(output);
  const requests = [];
  const saved = new Map(); const settings = new Map(Object.entries({ downloadDirectory: pathToFileURL(output).href, ...options }));
  let failCopy = false;
  class OriginalFile {
    async fetch() {
      return new Promise((resolve, reject) => {
        const request = { resolve, reject, transfer: this, path: join(directory, 'original-' + requests.length) };
        this.request = request; requests.push(request);
      });
    }
    cancel() { this.request?.reject(new Error('CANCELLED')); }
    static remove(path) { try { fs.unlinkSync(path); } catch {} }
  }
  const platform = {
    OriginalFile, BackgroundTransfer: class { init() {} setActive() {} update() {} },
    image: { createImageSource: () => ({ getImageInfo: async () => ({ size: { width: 4000, height: 6000 } }), release() {} }) },
    SettingsStore: { shared: {
      text: (key, fallback = '') => settings.get(key) ?? fallback,
      number: (key, fallback) => Number(settings.get(key) ?? fallback),
      bool: (key, fallback) => settings.has(key) ? String(settings.get(key)) === 'true' : fallback,
      set: async (key, value) => settings.set(key, value), onChange() {}
    } },
    preferences: { getPreferencesSync: () => ({ getSync: (key, fallback) => saved.get(key) ?? fallback, putSync: (key, value) => saved.set(key, value), flush: async () => {} }) },
    fileUri: { FileUri: class { constructor(uri) { this.path = fileURLToPath(uri); } } },
    fileIo: {
      access: async path => io.access(path).then(() => true, () => false),
      mkdir: (path) => io.mkdir(path, { recursive: true }),
      copyFile: async (from, to) => { if (failCopy) throw new Error('DISK_FULL'); await io.copyFile(from, to); },
      rename: io.rename, unlink: io.unlink, stat: io.stat
    },
    core: { dispatch: (_operation, input) => {
      const { artwork, indices } = JSON.parse(input);
      return JSON.stringify(indices.map(index => ({ index, url: artwork.originalPages[index], fileName: artwork.id + '_p' + index + '.png', userId: artwork.userId, expectedWidth: 4000, expectedHeight: 6000 })));
    } }, picker: {}
  };
  const key = 'pixmonyQueue' + directory.split('/').at(-1).replaceAll('-', ''); globalThis[key] = platform;
  const source = (await io.readFile(new URL('../entry/src/main/ets/services/DownloadQueue.ets', import.meta.url), 'utf8')).replace(/^import .*;\n/gm, '');
  const path = join(directory, 'DownloadQueue.ts');
  await io.writeFile(path, 'const { core, fileIo, fileUri, picker, preferences, OriginalFile, SettingsStore, image, BackgroundTransfer } = globalThis[' + JSON.stringify(key) + '];\n' + source);
  const { DownloadQueue } = await import(pathToFileURL(path).href);
  const queue = new DownloadQueue(); queue.init({ cacheDir: directory });
  t.after(async () => {
    for (const task of queue.list()) queue.cancel(task.key);
    await setTimeout(10); delete globalThis[key]; await io.rm(directory, { recursive: true, force: true });
  });
  return { queue, requests, output, saved, settings,
    failCopy: () => { failCopy = true; },
    complete: async (index, content = 'original bytes') => {
      const req = requests[index]; await io.writeFile(req.path, content); req.resolve(req.path);
    }
  };
}
const art = { id: '42', title: 'Original', userId: '7', originalPages: ['p0', 'p1', 'p2'] };
async function until(condition) {
  for (let i = 0; i < 100 && !condition(); ++i) await setTimeout(5);
  assert(condition(), 'expected queue transition');
}
test('queue limits execution, survives page owners, preserves bytes and skips saved originals', async t => {
  const f = await fixture(t);
  assert.equal(await f.queue.enqueue(art, [0, 1, 2]), 3);
  assert.equal(f.requests.length, 2);
  assert.deepEqual(f.queue.list().map(task => task.status), ['running', 'running', 'queued']);
  assert.equal(await f.queue.enqueue(art, [0]), 0);
  await f.complete(0, 'original PNG bytes, no resizing');
  await until(() => f.requests.length === 3);
  await f.complete(1); await f.complete(2);
  await until(() => f.queue.list().every(task => task.status === 'success'));
  assert.equal(await io.readFile(join(f.output, '42_p0.png'), 'utf8'), 'original PNG bytes, no resizing');
  assert.equal(await f.queue.enqueue(art, [0]), 0);
  assert(f.queue.list().every(task => task.width === 4000 && task.height === 6000));
});
test('cancel and immediate retry wait for old cleanup and cannot publish stale success', async t => {
  const f = await fixture(t, { maxConcurrentDownloads: '1' });
  await f.queue.enqueue(art, [0, 1]);
  f.queue.cancel('42:0'); f.queue.retry('42:0');
  await until(() => f.requests.length === 2);
  f.requests[0].resolve('/old/late/path');
  await f.complete(1, 'retried original');
  await until(() => f.requests.length === 3);
  await f.complete(2);
  await until(() => f.queue.list().every(task => task.status === 'success'));
  assert.equal(await io.readFile(join(f.output, '42_p0.png'), 'utf8'), 'retried original');
});
test('failed target commit never leaves a completed record or partial target', async t => {
  const f = await fixture(t); f.failCopy();
  await f.queue.enqueue(art, [0]); await f.complete(0);
  await until(() => f.queue.list()[0].status === 'failed');
  assert.deepEqual(await io.readdir(f.output), []);
  assert.equal(f.queue.list()[0].progress, 0);
});
