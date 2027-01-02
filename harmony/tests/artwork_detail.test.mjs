import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { setImmediate } from 'node:timers/promises';

// 直接执行详情状态与控件计时器，覆盖预加载页面和迟到响应的竞态。
const directory = await mkdtemp(join(tmpdir(), 'pixmony-detail-'));
async function load(name) {
  const source = (await readFile(new URL('../entry/src/main/ets/model/' + name + '.ets', import.meta.url), 'utf8')).replace(/^import .*;$/gm, '');
  const path = join(directory, name + '.ts'); await writeFile(path, source);
  return import(pathToFileURL(path).href);
}
const { ArtworkDetailModel, PreviewControls } = await load('ArtworkDetailModel');
const { ArtworkNavigation } = await load('ArtworkNavigation');
const { commentParts } = await load('CommentText');
await rm(directory, { recursive: true, force: true });
const artwork = id => ({ id, userId: 'author-' + id });
const deferred = () => { let resolve, reject; const promise = new Promise((r, j) => { resolve = r; reject = j; }); return { promise, resolve, reject }; };

test('artwork detail publishes before author previews and isolates their failure', async () => {
  const author = deferred(); let state;
  const model = new ArtworkDetailModel(async id => ({ ...artwork(id), title: 'fresh' }), () => author.promise, value => { state = value; });
  const load = model.load(artwork('7')); await setImmediate();
  assert.equal(state.busy, false); assert.equal(state.artwork.title, 'fresh'); assert.equal(state.worksFailed, false);
  author.reject(Error('offline')); await load;
  assert.equal(state.worksFailed, true); assert.equal(state.failed, false); assert.equal(state.artwork.title, 'fresh');
});

test('changing or disposing artwork ignores old detail and author results', async () => {
  const details = new Map(), authors = new Map(); let state;
  const model = new ArtworkDetailModel(id => { const d = deferred(); details.set(id, d); return d.promise; }, id => {
    const d = deferred(); authors.set(id, d); return d.promise;
  }, value => { state = value; });
  const old = model.load(artwork('old')); const current = model.load(artwork('new'));
  details.get('new').resolve(artwork('new')); authors.get('author-new').resolve({ items: [artwork('preview-new')] }); await current;
  const snapshot = state;
  details.get('old').resolve(artwork('old')); authors.get('author-old').resolve({ items: [artwork('preview-old')] }); await old;
  assert.strictEqual(state, snapshot);
  const disposed = model.load(artwork('disposed')); const beforeDispose = state; model.dispose();
  details.get('disposed').reject(Error('late')); authors.get('author-disposed').resolve({ items: [] }); await disposed;
  assert.strictEqual(state, beforeDispose);
});

test('author previews survive detail failure and the fallback artwork remains usable', async () => {
  let state;
  const model = new ArtworkDetailModel(async () => { throw Error('offline'); }, async () => ({ items: [artwork('preview')] }), value => { state = value; });
  await model.load(artwork('7')); assert.equal(state.failed, true); assert.equal(state.busy, false);
  assert.equal(state.artwork.id, '7'); assert.equal(state.works[0].id, 'preview');
});

test('preview controls consume the first hidden tap and suspend hiding outside images or under a sheet', () => {
  const scheduled = new Map(); let next = 0; let shown; let automatic = true;
  const controls = new PreviewControls(() => automatic, value => { shown = value; }, (action, delay) => {
    assert.equal(delay, 3000); scheduled.set(++next, action); return next;
  }, id => scheduled.delete(id));
  const tick = () => { const [id, action] = [...scheduled][0]; scheduled.delete(id); action(); };
  controls.activate(true); assert.equal(shown, true); assert.equal(scheduled.size, 1);
  tick(); assert.equal(shown, false); assert.equal(controls.imageTap(), false); assert.equal(shown, true);
  assert.equal(controls.imageTap(), true); assert.equal(scheduled.size, 1);
  controls.imageArea(false); assert.equal(scheduled.size, 0); assert.equal(shown, true);
  controls.imageArea(true); controls.setOverlay(true); assert.equal(scheduled.size, 0);
  controls.setOverlay(false); assert.equal(scheduled.size, 1);
  controls.activate(false); assert.equal(scheduled.size, 0);
  automatic = false; controls.activate(true); assert.equal(scheduled.size, 0); assert.equal(controls.imageTap(), true);
});

test('artwork navigation snapshots source order and consumes it for one navigation only', () => {
  const items = [artwork('1'), artwork('2'), artwork('3')]; ArtworkNavigation.stage(items); items.pop();
  const fresh = { ...artwork('2'), title: 'fresh' }; const route = ArtworkNavigation.route(fresh);
  assert.equal(route.index, 1); assert.equal(route.items.length, 3); assert.strictEqual(route.items[1], fresh);
  assert.deepEqual(ArtworkNavigation.route(artwork('4')), { items: [artwork('4')], index: 0 });
});

test('comment emoji parsing preserves whitespace, repeated emoji and unknown markers', () => {
  const emoji = { id: 1, slug: 'smile', url: 'https://s.pximg.net/common/images/emoji/101.png' };
  const text = '猫 (unknown) (smile)\n(smile) end';
  const parts = commentParts(text, [emoji]);
  assert.equal(parts.map(part => part.text).join(''), text);
  assert.equal(parts.filter(part => part.url).length, 2);
  assert.equal(new Set(parts.map(part => part.offset)).size, parts.length);
  assert.deepEqual(commentParts('(smile)', [{ ...emoji, url: 'https://evil/emoji.png' }]), [{ offset: 0, text: '(smile)', url: '' }]);
});
