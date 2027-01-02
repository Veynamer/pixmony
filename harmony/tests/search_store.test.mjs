import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

// 直接执行实际存储模块，验证账号隔离及连续写入的持久化顺序。
const directory = await mkdtemp(join(tmpdir(), 'pixmony-search-'));
const source = (await readFile(new URL('../entry/src/main/ets/services/SearchStore.ets', import.meta.url), 'utf8'))
  .replace(/^import .*;$/gm, '');
await writeFile(join(directory, 'SearchStore.ts'), source);
const { SearchStore } = await import(pathToFileURL(join(directory, 'SearchStore.ts')).href);
await rm(directory, { recursive: true, force: true });

function harness(flush = async () => {}) {
  const values = new Map();
  const store = new SearchStore({
    getSync: (key, fallback) => values.get(key) ?? fallback,
    putSync: (key, value) => values.set(key, value.slice()), flush
  });
  return { store, values };
}

test('search tags and history are isolated by account and survive reopening', async () => {
  const { store, values } = harness();
  await store.toggleTag('7', ' 猫 ');
  await store.remember('7', '猫');
  await store.remember('7', 'manga');
  await store.remember('7', '猫');
  assert.deepEqual(store.load('7'), { tags: ['猫'], history: ['猫', 'manga'] });
  assert.deepEqual(store.load('8'), { tags: [], history: [] });
  const reopened = new SearchStore({ getSync: (key, fallback) => values.get(key) ?? fallback });
  assert.deepEqual(reopened.load('7'), store.load('7'));
  await store.toggleTag('8', '別');
  await store.toggleTag('7', '猫');
  await store.clearHistory('7');
  assert.deepEqual(store.load('7'), { tags: [], history: [] });
  assert.deepEqual(store.load('8').tags, ['別']);
  assert.throws(() => store.load(''));
});

test('rapid history writes preserve recent order and cap history at 30', async () => {
  const { store } = harness();
  await Promise.all(Array.from({ length: 40 }, (_, index) => store.remember('7', 'tag-' + index)));
  assert.equal(store.load('7').history.length, 30);
  assert.deepEqual(store.load('7').history.slice(0, 3), ['tag-39', 'tag-38', 'tag-37']);
  await store.remember('7', '   ');
  assert.equal(store.load('7').history.length, 30);
});

test('flush failures reach the caller and do not block later changes', async () => {
  let calls = 0;
  let flushing = false;
  const { store } = harness(async () => {
    assert.equal(flushing, false);
    flushing = true;
    await new Promise(resolve => setImmediate(resolve));
    flushing = false;
    if (++calls === 1) throw new Error('disk');
  });
  const first = store.toggleTag('7', 'first');
  const second = store.toggleTag('7', 'second');
  await assert.rejects(first, /disk/);
  await second;
  assert.deepEqual(store.load('7').tags, ['second', 'first']);
});

test('input history separates novels and IDs, deletes one item and omits user searches', async () => {
  const { store } = harness();
  await store.remember('7', '猫');
  await store.remember('7', '猫耳');
  await store.remember('7', 'story', 'novel');
  await store.remember('7', '42', 'illust', true);
  await store.remember('7', '99', 'novel', true);
  await store.remember('7', 'author', 'user');
  await store.removeHistory('7', '猫');
  assert.deepEqual(store.load('7').history, ['猫耳']);
  assert.deepEqual(store.load('7', 'novel').history, ['story']);
  assert.deepEqual(store.load('7', 'illust', true).history, ['42']);
  assert.deepEqual(store.load('7', 'novel', true).history, ['99']);
  assert.deepEqual(store.load('7', 'user').history, []);
  await store.removeHistory('7', '42', 'illust', true);
  assert.deepEqual(store.load('7', 'illust', true).history, []);
  assert.deepEqual(store.load('8').history, []);
});
