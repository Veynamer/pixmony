import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

export class UserStore {
  private storage: preferences.Preferences;
  private writes: Promise<void> = Promise.resolve();
  constructor(context: common.Context) { this.storage = preferences.getPreferencesSync(context, { name: 'pixmony-users' }); }
  blocked(owner: string): string[] { return (this.storage.getSync(owner + '.blocked', []) as string[]).slice(); }
  async block(owner: string, id: string, blocked: boolean): Promise<void> {
    const ids = this.blocked(owner).filter((value: string) => value !== id);
    if (blocked) ids.push(id);
    this.storage.putSync(owner + '.blocked', ids);
    this.writes = this.writes.catch(() => {}).then(() => this.storage.flush());
    await this.writes;
  }
}
