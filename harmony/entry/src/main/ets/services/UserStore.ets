import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

export class UserStore {
  private storage: preferences.Preferences;
  private writes: Promise<void> = Promise.resolve();
  constructor(context: common.Context) { this.storage = preferences.getPreferencesSync(context, { name: 'pixmony-users' }); }
  blocked(owner: string): string[] { return (this.storage.getSync(owner + '.blocked', []) as string[]).slice(); }
  entries(owner: string, kind: string): string[] { return (this.storage.getSync(owner + '.' + (kind === 'users' ? 'blocked' : kind), []) as string[]).slice(); }
  async setEntry(owner: string, kind: string, value: string, blocked: boolean): Promise<void> {
    const key = kind === 'users' ? 'blocked' : kind;
    const values = this.entries(owner, key).filter((entry: string) => entry !== value);
    if (blocked && value.trim()) values.push(value.trim());
    this.storage.putSync(owner + '.' + key, values);
    this.writes = this.writes.catch(() => {}).then(() => this.storage.flush()); await this.writes;
  }
  async block(owner: string, id: string, blocked: boolean): Promise<void> {
    const ids = this.blocked(owner).filter((value: string) => value !== id);
    if (blocked) ids.push(id);
    this.storage.putSync(owner + '.blocked', ids);
    this.writes = this.writes.catch(() => {}).then(() => this.storage.flush());
    await this.writes;
  }
}
