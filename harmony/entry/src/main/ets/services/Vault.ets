import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

export class Vault {
  private static query(): asset.AssetMap {
    let q: asset.AssetMap = new Map();
    q.set(asset.Tag.ALIAS, new util.TextEncoder().encodeInto('pixmony.pixiv.refresh'));
    return q;
  }
  static async read(): Promise<string> {
    let q = Vault.query();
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
  static async save(token: string): Promise<void> {
    const data = new util.TextEncoder().encodeInto(token);
    if (data.length === 0 || data.length >= 1024) throw new Error('TOKEN_SIZE');
    let q = Vault.query();
    q.set(asset.Tag.SECRET, data);
    q.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_UNLOCKED);
    q.set(asset.Tag.CONFLICT_RESOLUTION, asset.ConflictResolution.OVERWRITE);
    await asset.add(q);
  }
  static async clear(): Promise<void> {
    try { await asset.remove(Vault.query()); }
    catch (error) { if ((error as BusinessError).code !== 24000002) throw new Error('VAULT_ERROR'); }
  }
}
