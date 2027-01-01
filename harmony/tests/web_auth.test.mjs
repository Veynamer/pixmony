import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

// Node 直接执行去除类型标注的实际业务模块，系统 API 由标准库替代。
const directory = await mkdtemp(join(tmpdir(), 'pixmony-web-auth-'));
const source = (await readFile(new URL('../entry/src/main/ets/services/WebAuth.ets', import.meta.url), 'utf8'))
  .replace(/^import .*;\n/gm, '');
const platform = [
  "import { randomBytes, createHash } from 'node:crypto';",
  'const cryptoFramework = {',
  '  createRandom: () => ({ generateRandomSync: (size: number) => ({ data: randomBytes(size) }) }),',
  '  createMd: (_algorithm: string) => {',
  "    const hash = createHash('sha256');",
  '    return { updateSync: (blob: { data: Uint8Array }) => hash.update(blob.data),',
  '      digestSync: () => ({ data: hash.digest() }) };',
  '  }',
  '};',
  'const util = {',
  '  TextEncoder: class { encodeInto(value: string): Uint8Array { return new TextEncoder().encode(value); } },',
  "  Base64Helper: class { encodeToStringSync(value: Uint8Array): string { return Buffer.from(value).toString('base64'); } }",
  '};',
  'const core = { dispatch: (_op: string, input: string) => {',
  '  const uri = new URL(JSON.parse(input).uri);',
  "  if (uri.protocol !== 'pixiv:' || uri.host !== 'account' || !uri.searchParams.get('code')) throw new Error('BAD_CALLBACK');",
  "  return JSON.stringify({ code: uri.searchParams.get('code') });",
  '} };'
].join('\n');
await writeFile(join(directory, 'WebAuth.ts'), platform + '\n' + source);
const { WebAuth } = await import(pathToFileURL(join(directory, 'WebAuth.ts')).href);
await rm(directory, { recursive: true, force: true });

test('PKCE challenge matches verifier and callback can only be consumed once', () => {
  const auth = new WebAuth();
  const url = new URL(auth.begin());
  assert.equal(url.origin + url.pathname, 'https://app-api.pixiv.net/web/v1/login');
  assert.equal(url.searchParams.get('code_challenge_method'), 'S256');
  const [code, verifier] = auth.consume('pixiv://account/login?code=auth-code');
  assert.equal(code, 'auth-code');
  assert.match(verifier, /^[A-Za-z0-9_-]{43}$/);
  assert.equal(url.searchParams.get('code_challenge'), createHash('sha256').update(verifier).digest('base64url'));
  assert.throws(() => auth.consume('pixiv://account/login?code=auth-code'));
});
test('cancel and expiry invalidate the pending attempt', (t) => {
  const auth = new WebAuth();
  auth.begin(); auth.clear();
  assert.throws(() => auth.consume('pixiv://account/login?code=code'));
  const now = Date.now();
  auth.begin();
  t.mock.method(Date, 'now', () => now + 11 * 60 * 1000);
  assert.throws(() => auth.consume('pixiv://account/login?code=code'));
});
test('retry uses a fresh verifier and invalid callback does not consume an attempt', () => {
  const auth = new WebAuth();
  const first = new URL(auth.begin()).searchParams.get('code_challenge');
  auth.clear();
  const next = new URL(auth.begin()).searchParams.get('code_challenge');
  assert.notEqual(first, next);
  assert.throws(() => auth.consume('pixiv://wrong/login?code=code'));
  assert.equal(auth.consume('pixiv://account/login?code=code')[0], 'code');
});
