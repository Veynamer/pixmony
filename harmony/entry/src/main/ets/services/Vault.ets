import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

export class Vault {
  private static query(alias: string = 'pixmony.pixiv.refresh'): asset.AssetMap {
    let q: asset.AssetMap = new Map();
    q.set(asset.Tag.ALIAS, new util.TextEncoder().encodeInto(alias));
    return q;
  }
  static async read(): Promise<string> { return Vault.readNamed('refresh'); }
  static async readNamed(name: string): Promise<string> {
    let q = Vault.query(name === 'refresh' ? 'pixmony.pixiv.refresh' : 'pixmony.' + name);
    q.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
    try {
      let rows = await asset.query(q);
      if (rows.length === 0) return '';
      return util.TextDecoder.create('utf-8').decodeToString(rows[0].get(asset.Tag.SECRET) as Uint8Array);
    } catch (error) {
      if ((error as BusinessError).code === 24000002) return '';
      throw new Error('VAULT_ERROR');
    }
  }
  static async save(token: string): Promise<void> { await Vault.saveNamed('refresh', token); }
  static async saveNamed(name: string, token: string): Promise<void> {
    if (!token) { await Vault.clearNamed(name); return; }
    const data = new util.TextEncoder().encodeInto(token);
    if (data.length === 0 || data.length >= 1024) throw new Error('TOKEN_SIZE');
    let q = Vault.query(name === 'refresh' ? 'pixmony.pixiv.refresh' : 'pixmony.' + name);
    q.set(asset.Tag.SECRET, data);
    q.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_UNLOCKED);
    q.set(asset.Tag.CONFLICT_RESOLUTION, asset.ConflictResolution.OVERWRITE);
    await asset.add(q);
  }
  static async clear(): Promise<void> { await Vault.clearNamed('refresh'); }
  static async clearNamed(name: string): Promise<void> {
    try { await asset.remove(Vault.query(name === 'refresh' ? 'pixmony.pixiv.refresh' : 'pixmony.' + name)); }
    catch (error) { if ((error as BusinessError).code !== 24000002) throw new Error('VAULT_ERROR'); }
  }
}
