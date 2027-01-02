import { preferences } from '@kit.ArkData';
import { SearchFilter } from '../model/Models';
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
  loadFilter(owner: string, kind: string, revision: string = ''): SearchFilter | undefined {
    try {
      const stored = JSON.parse(this.storage.getSync(this.key(owner, kind + '.filter'), '{}') as string) as SavedSearchFilter;
      if (stored.revision !== revision || !stored.filter) return undefined;
      const filter = stored.filter;
      if (!['partial_match_for_tags', 'exact_match_for_tags', 'title_and_caption'].includes(filter.target) ||
        !['date_desc', 'date_asc', 'popular_desc', 'popular_male_desc', 'popular_female_desc'].includes(filter.sort)) return undefined;
      return filter;
    } catch (_) { return undefined; }
  }
  saveFilter(owner: string, kind: string, filter: SearchFilter, revision: string = ''): Promise<void> {
    const saved: SavedSearchFilter = { revision: revision, filter: filter };
    this.storage.putSync(this.key(owner, kind + '.filter'), JSON.stringify(saved));
    this.writes = this.writes.catch(() => {}).then(() => this.storage.flush()); return this.writes;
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

interface SavedSearchFilter { revision: string; filter: SearchFilter; }
