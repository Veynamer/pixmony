import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Session } from '../model/Models';
import { Vault } from './Vault';
export interface SavedAccount { id: string; name: string; }
export class AccountStore {
  static readonly shared: AccountStore = new AccountStore();
  private storage?: preferences.Preferences;
  init(context: common.Context): void { this.storage = preferences.getPreferencesSync(context, { name: 'pixmony-accounts' }); }
  list(): SavedAccount[] { try { return JSON.parse(this.storage?.getSync('accounts', '[]') as string ?? '[]') as SavedAccount[]; } catch (_) { return []; } }
  async save(session: Session): Promise<void> {
    await Vault.saveNamed('account-' + session.userId, session.refreshToken);
    const accounts = this.list().filter((entry: SavedAccount) => entry.id !== session.userId);
    accounts.push({ id: session.userId, name: session.name });
    this.storage?.putSync('accounts', JSON.stringify(accounts)); await this.storage?.flush();
  }
  async remove(id: string): Promise<void> {
    await Vault.clearNamed('account-' + id);
    this.storage?.putSync('accounts', JSON.stringify(this.list().filter((entry: SavedAccount) => entry.id !== id))); await this.storage?.flush();
  }
}
