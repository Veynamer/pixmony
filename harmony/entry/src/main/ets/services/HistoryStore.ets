import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Artwork, Novel } from '../model/Models';
import { SettingsStore } from './SettingsStore';

export interface HistoryEntry { id: string; kind: string; time: number; artwork?: Artwork; novel?: Novel; }
export class HistoryStore {
  static readonly shared: HistoryStore = new HistoryStore();
  private storage?: preferences.Preferences;
  private writes: Promise<void> = Promise.resolve();
  init(context: common.Context): void { this.storage = preferences.getPreferencesSync(context, { name: 'pixmony-history' }); }
  list(owner: string): HistoryEntry[] {
    try { return JSON.parse(this.storage?.getSync(owner, '[]') as string ?? '[]') as HistoryEntry[]; } catch (_) { return []; }
  }
  async record(owner: string, artwork?: Artwork, novel?: Novel): Promise<void> {
    if (!owner || !SettingsStore.shared.bool('historyEnabled', true)) return;
    const id = artwork?.id ?? novel?.id ?? ''; if (!id) return;
    const kind = artwork ? 'illust' : 'novel';
    let entries = [{ id: id, kind: kind, time: Date.now(), artwork: artwork, novel: novel } as HistoryEntry,
      ...this.list(owner).filter((entry: HistoryEntry) => entry.id !== id || entry.kind !== kind)];
    if (!SettingsStore.shared.bool('historyUnlimited') && SettingsStore.shared.bool('historyAutoClean', true)) {
      entries = entries.slice(0, Math.max(5, Math.min(10000, SettingsStore.shared.number('historyMaxEntries', 2000))));
    }
    await this.replace(owner, entries);
  }
  async replace(owner: string, entries: HistoryEntry[]): Promise<void> {
    this.storage?.putSync(owner, JSON.stringify(entries));
    this.writes = this.writes.catch(() => {}).then(() => this.storage?.flush()); await this.writes;
  }
}
