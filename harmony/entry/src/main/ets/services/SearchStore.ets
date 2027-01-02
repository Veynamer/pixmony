import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

export interface SearchData { tags: string[]; history: string[]; }

export class SearchStore {
  private storage: preferences.Preferences;
  private writes: Promise<void> = Promise.resolve();
  constructor(storage: preferences.Preferences) { this.storage = storage; }

  static open(context: common.Context): SearchStore {
    return new SearchStore(preferences.getPreferencesSync(context, { name: 'pixmony-search' }));
  }
  private key(owner: string, kind: string): string {
    if (!/^\d+$/.test(owner)) throw new Error('ACCOUNT_REQUIRED');
    return owner + '.' + kind;
  }
  private read(owner: string, kind: string): string[] {
    const value = this.storage.getSync(this.key(owner, kind), []) as string[];
    return value.slice();
  }
  load(owner: string): SearchData {
    return { tags: this.read(owner, 'tags'), history: this.read(owner, 'history') };
  }
  private write(owner: string, kind: string, values: string[]): Promise<void> {
    this.storage.putSync(this.key(owner, kind), values);
    this.writes = this.writes.catch(() => {}).then(() => this.storage.flush());
    return this.writes;
  }
  remember(owner: string, word: string): Promise<void> {
    const query = word.trim();
    if (!query) return Promise.resolve();
    return this.write(owner, 'history', [query, ...this.read(owner, 'history').filter((value: string) => value !== query)].slice(0, 30));
  }
  clearHistory(owner: string): Promise<void> { return this.write(owner, 'history', []); }
  toggleTag(owner: string, word: string): Promise<void> {
    const tag = word.trim();
    if (!tag) return Promise.resolve();
    const tags = this.read(owner, 'tags');
    return this.write(owner, 'tags', tags.includes(tag) ? tags.filter((value: string) => value !== tag) : [tag, ...tags]);
  }
}
