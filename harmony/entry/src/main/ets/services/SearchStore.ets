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
  load(owner: string, kind: string = 'illust', byId: boolean = false): SearchData {
    return { tags: this.read(owner, 'tags'), history: kind === 'user' ? [] : this.read(owner, this.historyKey(kind, byId)) };
  }
  private write(owner: string, kind: string, values: string[]): Promise<void> {
    this.storage.putSync(this.key(owner, kind), values);
    this.writes = this.writes.catch(() => {}).then(() => this.storage.flush());
    return this.writes;
  }
  private historyKey(kind: string, byId: boolean): string {
    return (byId ? 'id-' : '') + (kind === 'novel' ? 'novel-history' : 'history');
  }
  remember(owner: string, word: string, kind: string = 'illust', byId: boolean = false): Promise<void> {
    if (kind === 'user') return Promise.resolve();
    const query = word.trim();
    if (!query) return Promise.resolve();
    const key = this.historyKey(kind, byId);
    return this.write(owner, key, [query, ...this.read(owner, key).filter((value: string) => value !== query)].slice(0, 30));
  }
  clearHistory(owner: string): Promise<void> { return this.write(owner, 'history', []); }
  removeHistory(owner: string, word: string, kind: string = 'illust', byId: boolean = false): Promise<void> {
    const key = this.historyKey(kind, byId);
    return this.write(owner, key, this.read(owner, key).filter((value: string) => value !== word));
  }
  toggleTag(owner: string, word: string): Promise<void> {
    const tag = word.trim();
    if (!tag) return Promise.resolve();
    const tags = this.read(owner, 'tags');
    return this.write(owner, 'tags', tags.includes(tag) ? tags.filter((value: string) => value !== tag) : [tag, ...tags]);
  }
}
