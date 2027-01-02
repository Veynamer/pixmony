import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

// 直接执行实际模块，用调用计数验证缓存，不依赖不稳定的耗时阈值。
async function fixture(t) {
  const directory = await mkdtemp(join(tmpdir(), 'pixmony-settings-'));
  let resourceCalls = 0; let bridgeReads = 0; let flushes = 0; let fail = false;
  const saved = new Map([['theme', 'system']]);
  const platform = {
    $r: (name) => { ++resourceCalls; return { id: name }; },
    preferences: { getPreferencesSync: () => ({
      getAllSync: () => { ++bridgeReads; return Object.fromEntries(saved); },
      getSync: () => { ++bridgeReads; throw new Error('unexpected render-time bridge read'); },
      putSync: (key, value) => saved.set(key, value), deleteSync: key => saved.delete(key),
      flush: async () => { ++flushes; if (fail) { fail = false; throw new Error('STORAGE_ERROR'); } }
    }) },
    i18n: { System: { getSystemLanguage: () => 'en' } },
    ConfigurationConstant: { ColorMode: { COLOR_MODE_DARK: 1, COLOR_MODE_LIGHT: 0, COLOR_MODE_NOT_SET: -1 } }
  };
  const key = 'pixmonySettings' + directory.split('/').at(-1).replaceAll('-', ''); globalThis[key] = platform;
  const catalogSource = await readFile(new URL('../entry/src/main/ets/model/SettingsCatalog.ets', import.meta.url), 'utf8');
  await writeFile(join(directory, 'Catalog.ts'), 'const { $r } = globalThis[' + JSON.stringify(key) + '];\n' + catalogSource);
  const catalog = await import(pathToFileURL(join(directory, 'Catalog.ts')).href); platform.settingDefinition = catalog.settingDefinition;
  const source = (await readFile(new URL('../entry/src/main/ets/services/SettingsStore.ets', import.meta.url), 'utf8')).replace(/^import .*;\n/gm, '');
  await writeFile(join(directory, 'SettingsStore.ts'), 'const { preferences, i18n, ConfigurationConstant, settingDefinition } = globalThis[' + JSON.stringify(key) + '];\n' + source);
  const { SettingsStore } = await import(pathToFileURL(join(directory, 'SettingsStore.ts')).href);
  const store = new SettingsStore(); store.init({ getApplicationContext: () => ({ setColorMode() {}, setLanguage() {} }) });
  t.after(async () => { delete globalThis[key]; await rm(directory, { recursive: true, force: true }); });
  return { store, saved, catalog, counts: () => ({ resourceCalls, bridgeReads, flushes }), failNext: () => { fail = true; } };
}
test('settings rendering reuses the catalog and never calls the preferences bridge after init', async t => {
  const f = await fixture(t); const rows = f.catalog.settingItems('browsing'); const counts = f.counts();
  for (let i = 0; i < 10000; ++i) {
    assert.strictEqual(f.catalog.settingItems('browsing'), rows); f.store.text('theme'); f.store.bool('autoHidePreviewControls', true);
  }
  assert.deepEqual(f.counts(), counts); assert.equal(counts.bridgeReads, 1);
  const changes = []; f.store.onChange(keys => changes.push(keys));
  await f.store.set('theme', 'system'); assert.equal(f.counts().flushes, 0); assert.deepEqual(changes, []);
  await f.store.set('maxConcurrentDownloads', '3'); assert.deepEqual(changes, [['maxConcurrentDownloads']]);
});
test('batched settings validate before writing, recover a failed flush and preserve write order', async t => {
  const f = await fixture(t); const changes = []; f.store.onChange(keys => changes.push(keys));
  await assert.rejects(f.store.setMany({ theme: 'dark', maxConcurrentDownloads: '100' }));
  assert.equal(f.store.text('theme'), 'system'); assert.equal(f.saved.get('theme'), 'system');
  await assert.rejects(f.store.set('aiApiKey', 'secret-must-use-asset-store'));
  f.failNext(); await assert.rejects(f.store.set('theme', 'dark'), /STORAGE_ERROR/);
  assert.equal(f.store.text('theme'), 'system'); assert.equal(f.saved.get('theme'), 'system');
  assert.deepEqual(changes, []);
  await Promise.all([f.store.set('theme', 'dark'), f.store.set('theme', 'light')]);
  assert.equal(f.store.text('theme'), 'light'); assert.deepEqual(changes, [['theme'], ['theme']]);
});
