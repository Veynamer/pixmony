import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { setImmediate } from 'node:timers/promises';

// 直接执行实际分页模块，覆盖重复滚动回调、失败重试和会话切换竞态。
const directory = await mkdtemp(join(tmpdir(), 'pixmony-feed-'));
const source = (await readFile(new URL('../entry/src/main/ets/model/FeedModel.ets', import.meta.url), 'utf8'))
  .replace(/^import .*;$/gm, '');
await writeFile(join(directory, 'FeedModel.ts'), source);
const { FeedModel } = await import(pathToFileURL(join(directory, 'FeedModel.ts')).href);
await rm(directory, { recursive: true, force: true });

function harness() {
  const requests = [];
  let state;
  const model = new FeedModel((operation, args) => new Promise((resolve, reject) => {
    requests.push({ operation, args, resolve, reject });
  }), (value) => { state = value; });
  model.reset('recommended', {});
  return { model, requests, get state() { return state; } };
}
const page = (ids, next = '') => ({ items: ids.map((id) => ({ id: String(id) })), next });

test('scroll appends automatically once, deduplicates overlap and keeps the last page', async () => {
  const h = harness(); h.model.activate(true);
  h.requests[0].resolve(page([0, 1, 2, 3, 4, 5, 6, 7], 'page-2'));
  await setImmediate();
  h.model.visible(7); h.model.visible(7); h.model.visible(7);
  assert.equal(h.requests.length, 2);
  assert.equal(h.requests[1].operation, 'next');
  assert.deepEqual(h.requests[1].args, { next: 'page-2' });
  h.requests[1].resolve(page([6, 7, 8, 9, 10, 11])); await setImmediate();
  assert.equal(h.state.items.length, 12);
  h.model.visible(11);
  assert.equal(h.requests.length, 2);
});
test('a short viewport page continues loading and repeated cursors terminate', async () => {
  const h = harness(); h.model.activate(true);
  h.requests[0].resolve(page([1, 2, 3, 4], 'page-2')); await setImmediate();
  h.model.visible(3);
  h.requests[1].resolve(page([5], 'page-3')); await setImmediate();
  assert.equal(h.requests.length, 3);
  h.requests[2].resolve(page([6], 'page-2')); await setImmediate();
  assert.equal(h.state.next, '');
  h.model.visible(5);
  assert.equal(h.requests.length, 3);
});
test('an append failure preserves content and waits for explicit retry', async () => {
  const h = harness(); h.model.activate(true);
  h.requests[0].resolve(page([1, 2, 3, 4], 'page-2')); await setImmediate();
  h.model.visible(3);
  h.requests[1].reject(new Error('offline')); await setImmediate();
  assert.equal(h.state.items.length, 4);
  assert.equal(h.state.failed, true);
  h.model.visible(3); h.model.visible(3);
  assert.equal(h.requests.length, 2);
  h.model.retry();
  assert.deepEqual(h.requests[2].args, { next: 'page-2' });
  h.requests[2].resolve(page([5])); await setImmediate();
  assert.equal(h.state.failed, false);
  assert.equal(h.state.items.length, 5);
});
test('reset ignores an old in-flight result and inactive screens do not fetch', async () => {
  const h = harness(); h.model.activate(true);
  h.model.activate(false); h.model.reset('search', { word: 'new' });
  h.requests[0].resolve(page([1], 'old-cursor')); await setImmediate();
  assert.equal(h.state.items.length, 0);
  assert.equal(h.requests.length, 1);
  h.model.activate(true);
  assert.equal(h.requests[1].operation, 'search');
  assert.deepEqual(h.requests[1].args, { word: 'new' });
  h.requests[1].resolve(page([2])); await setImmediate();
  assert.deepEqual(h.state.items.map((item) => item.id), ['2']);
});

test('single-page previews stop at the server limit and reset when the search changes', async () => {
  const h = harness(); h.model.activate(true);
  h.requests[0].resolve({ ...page([1, 2]), singlePage: true }); await setImmediate();
  h.model.visible(1);
  assert.equal(h.state.singlePage, true);
  assert.equal(h.requests.length, 1);
  h.model.reset('search', { word: 'latest', sort: 'date_desc' });
  assert.equal(h.state.singlePage, undefined);
  h.requests[1].resolve(page([3], 'page-2')); await setImmediate();
  h.model.visible(0);
  assert.equal(h.requests.length, 3);
});

test('blocking removes loaded rows while keeping the cursor and pending append', async () => {
  const h = harness(); h.model.activate(true);
  h.requests[0].resolve(page([1, 2, 3, 4, 5, 6], 'page-2')); await setImmediate();
  h.model.visible(5);
  h.model.retain(item => item.id !== '2');
  assert.deepEqual(h.state.items.map(item => item.id), ['1', '3', '4', '5', '6']);
  assert.equal(h.state.busy, true); assert.equal(h.state.next, 'page-2');
  h.requests[1].resolve(page([7, 8, 9, 10])); await setImmediate();
  assert.deepEqual(h.state.items.map(item => item.id), ['1', '3', '4', '5', '6', '7', '8', '9', '10']);
  assert.equal(h.requests.length, 2);
});

test('manual paging stops scroll requests, keeps pages separate and reuses previous pages', async () => {
  const h = harness(); h.model.setManualPaging(true); h.model.activate(true);
  h.requests[0].resolve(page([1, 2], 'page-2')); await setImmediate();
  h.model.visible(1); assert.equal(h.requests.length, 1);
  h.model.nextPage(); h.requests[1].resolve(page([3, 4])); await setImmediate();
  assert.deepEqual(h.state.items.map(item => item.id), ['3', '4']); assert.equal(h.model.pageNumber(), 2);
  h.model.previousPage(); assert.deepEqual(h.state.items.map(item => item.id), ['1', '2']);
  h.model.nextPage(); assert.deepEqual(h.state.items.map(item => item.id), ['3', '4']); assert.equal(h.requests.length, 2);
  h.model.reset('search', { word: 'new' }); assert.equal(h.model.pageNumber(), 0);
});

test('sent and deleted comments survive overlapping initial and append responses', async () => {
  const h = harness(); h.model.activate(true);
  h.model.prepend({ id: 'new' });
  h.requests[0].resolve(page(['old', 'new', 'remove', 'four'], 'page-2')); await setImmediate();
  assert.deepEqual(h.state.items.map(item => item.id), ['new', 'old', 'remove', 'four']);
  h.model.visible(3); h.model.prepend({ id: 'newest' }); h.model.remove('remove');
  h.requests[1].resolve(page(['remove', 'newest', 'tail'])); await setImmediate();
  assert.deepEqual(h.state.items.map(item => item.id), ['newest', 'new', 'old', 'four', 'tail']);
  assert.equal(h.state.busy, false); assert.equal(h.state.next, '');
  h.model.reset('comments', { id: 'other' });
  h.requests[2].resolve(page(['remove'])); await setImmediate();
  assert.deepEqual(h.state.items.map(item => item.id), ['remove']);
});
