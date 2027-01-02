import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { setTimeout as delay } from 'node:timers/promises';

// 直接执行实际补全模型，验证防抖、光标词替换和失活后的旧响应。
const directory = await mkdtemp(join(tmpdir(), 'pixmony-input-'));
const source = (await readFile(new URL('../entry/src/main/ets/model/SearchInputModel.ets', import.meta.url), 'utf8'))
  .replace(/^import .*;$/gm, '');
await writeFile(join(directory, 'SearchInputModel.ts'), source);
const { SearchInputModel, completionToken, replaceCompletion } = await import(pathToFileURL(join(directory, 'SearchInputModel.ts')).href);
await rm(directory, { recursive: true, force: true });

test('completion follows the selected token and preserves exclusions and surrounding words', () => {
  assert.deepEqual(completionToken('landscape -猫 night', 12, 12), { word: '猫', start: 11, end: 12 });
  assert.equal(replaceCompletion('landscape -猫 night', 12, 12, '猫耳'), 'landscape -猫耳 night');
  assert.equal(replaceCompletion('first old last', 6, 9, 'new'), 'first new last');
  assert.equal(replaceCompletion('', 0, 0, '猫'), '猫');
});

test('completion debounces rapid typing and rejects responses for replaced or hidden input', async () => {
  const requests = [];
  let items, failed;
  const model = new SearchInputModel(word => new Promise((resolve, reject) => requests.push({ word, resolve, reject })),
    (next, error) => { items = next; failed = error; });
  model.update('c'); model.update('ca'); model.update('cat');
  assert.equal(requests.length, 0);
  await delay(340);
  assert.deepEqual(requests.map(r => r.word), ['cat']);
  model.update('dog');
  requests[0].resolve([{ name: 'old' }]); await delay(0);
  assert.deepEqual(items, []);
  await delay(340);
  requests[1].reject(new Error('network')); await delay(0);
  assert.equal(failed, true);
  model.update('new'); await delay(340);
  model.clear(); requests[2].resolve([{ name: 'hidden' }]); await delay(0);
  assert.deepEqual(items, []); assert.equal(failed, false);
  model.update('cancelled'); model.clear(); await delay(340);
  assert.equal(requests.length, 3);
});
