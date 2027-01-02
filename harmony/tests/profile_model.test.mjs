import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { setImmediate } from 'node:timers/promises';

// 执行实际主页模型，验证分区失败隔离、作者切换和网页补全重试。
const directory = await mkdtemp(join(tmpdir(), 'pixmony-profile-'));
const source = (await readFile(new URL('../entry/src/main/ets/model/ProfileModel.ets', import.meta.url), 'utf8')).replace(/^import .*;$/gm, '');
await writeFile(join(directory, 'ProfileModel.ts'), source);
const { ProfileModel } = await import(pathToFileURL(join(directory, 'ProfileModel.ts')).href);
await rm(directory, { recursive: true, force: true });
const profile = id => ({ id, name: 'Author ' + id });
const page = id => ({ items: [{ id }], next: 'unused-preview-cursor' });

test('profile loads the five upstream previews in order and isolates a failed section', async () => {
  const requests = [];
  let state;
  const model = new ProfileModel(async id => profile(id), async (operation, args) => {
    requests.push([operation, args]);
    if (operation === 'user' && args.kind === 'manga') throw Error('offline');
    return page(operation);
  }, async value => value, value => { state = value; });
  await model.load('7');
  assert.equal(state.profile.id, '7');
  assert.equal(state.busy, false);
  assert.equal(state.failed, false);
  assert.deepEqual(state.sections.map(s => s.key), ['illustrations', 'manga', 'novels', 'bookmarks', 'novelBookmarks']);
  assert.equal(state.sections[1].failed, true);
  assert.equal(state.sections[0].items.length, 1);
  assert.equal(state.sections[4].items.length, 1);
  assert.equal(requests.at(-1)[0], 'userNovels');
  assert.ok(requests.every(([,args]) => args.userId === '7'));
});

test('replaced authors and disposed pages reject old profile and web responses', async () => {
  let resolveProfile, resolveWeb, state;
  const model = new ProfileModel(id => id === 'old' ? new Promise(resolve => { resolveProfile = resolve; }) : Promise.resolve(profile(id)),
    async () => page('work'), value => new Promise(resolve => { resolveWeb = resolve; }), value => { state = value; });
  const old = model.load('old');
  await model.load('new');
  resolveProfile(profile('old')); await old;
  assert.equal(state.profile.id, 'new');
  const web = model.details('en');
  await setImmediate();
  await model.load('latest');
  resolveWeb({ ...profile('new'), comment: 'stale' }); await web;
  assert.equal(state.profile.id, 'latest');
  assert.equal(state.webBusy, false);
  const disposed = model.details('en');
  model.dispose(); const previous = state;
  resolveWeb({ ...profile('latest'), comment: 'disposed' }); await disposed;
  assert.strictEqual(state, previous);
});

test('details retain app data after failure, retry once and cache successful language', async () => {
  let calls = 0, state;
  const model = new ProfileModel(async id => profile(id), async () => page('work'), async value => {
    ++calls;
    if (calls === 1) throw Error('offline');
    return { ...value, comment: 'public profile' };
  }, value => { state = value; });
  await model.load('7');
  await model.details('en');
  assert.equal(state.profile.name, 'Author 7'); assert.equal(state.webBusy, false);
  await model.details('en'); await model.details('en');
  assert.equal(calls, 2); assert.equal(state.profile.comment, 'public profile');
  await model.details('ja'); assert.equal(calls, 3);
});
