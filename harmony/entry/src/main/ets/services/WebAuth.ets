import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';
import core from 'libpixmony.so';

export interface CallbackCode { code: string; }

export class WebAuth {
  private verifier: string = '';
  private deadline: number = 0;
  private used: boolean = false;
  begin(): string {
    this.clear();
    const random = cryptoFramework.createRandom().generateRandomSync(32).data;
    this.verifier = this.base64url(random);
    const digest = cryptoFramework.createMd('SHA256');
    digest.updateSync({ data: new util.TextEncoder().encodeInto(this.verifier) });
    const challenge = this.base64url(digest.digestSync().data);
    this.deadline = Date.now() + 10 * 60 * 1000;
    return 'https://app-api.pixiv.net/web/v1/login?code_challenge=' + challenge +
      '&code_challenge_method=S256&client=pixiv-android';
  }
  private base64url(data: Uint8Array): string {
    return new util.Base64Helper().encodeToStringSync(data).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  }
  consume(uri: string): string[] {
    if (!this.verifier || this.used || Date.now() >= this.deadline) throw new Error('AUTH_EXPIRED');
    const result = JSON.parse(core.dispatch('parseCallback', JSON.stringify({ uri: uri }))) as CallbackCode;
    const verifier = this.verifier;
    this.used = true; this.verifier = '';
    return [result.code, verifier];
  }
  clear(): void { this.verifier = ''; this.deadline = 0; this.used = false; }
}
