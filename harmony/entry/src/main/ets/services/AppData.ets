import { common } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { settingItems, SettingItem } from '../model/SettingsCatalog';
import { SettingsStore } from './SettingsStore';
import { HistoryStore, HistoryEntry } from './HistoryStore';
import { Client } from './Client';
import { Vault } from './Vault';

interface Backup { version: number; owner: string; settings: Record<string, string>; blocks: Record<string, string[]>; history: HistoryEntry[]; }
export class AppData {
  static async write(context: common.UIAbilityContext, name: string, text: string): Promise<void> {
    const options = new picker.DocumentSaveOptions(); options.newFileNames = [name];
    const uris = await new picker.DocumentViewPicker(context).save(options); if (!uris.length) return;
    const file = await fileIo.open(uris[0], fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    try { await fileIo.write(file.fd, text); } finally { await fileIo.close(file); }
  }
  static async clearCache(context: common.UIAbilityContext): Promise<void> {
    const names = await fileIo.listFile(context.cacheDir);
    for (const name of names) {
      const match = /^pixmony-original-(\d+)-/.exec(name);
      if (match && Date.now() - Number(match[1]) > 3600000) {
        try { await fileIo.unlink(context.cacheDir + '/' + name); } catch (_) {}
      }
    }
  }
  static async exportToken(context: common.UIAbilityContext): Promise<void> { await AppData.write(context, 'Pixmony-refresh-token.txt', await Vault.read()); }
  static async exportBackup(context: common.UIAbilityContext): Promise<void> {
    const settings: Record<string, string> = {};
    ['general', 'appearance', 'network', 'browsing', 'search', 'history', 'privacy', 'reader', 'ai', 'download'].forEach((section: string) => {
      settingItems(section).forEach((item: SettingItem) => { if (item.key !== 'aiApiKey') settings[item.key] = SettingsStore.shared.text(item.key, item.fallback); });
    });
    const blocks: Record<string, string[]> = {};
    ['users', 'tags', 'artworks', 'novels'].forEach((kind: string) => { blocks[kind] = Client.shared.blockedEntries(kind); });
    const backup: Backup = { version: 1, owner: Client.shared.userId(), settings: settings, blocks: blocks, history: HistoryStore.shared.list(Client.shared.userId()) };
    await AppData.write(context, 'Pixmony-backup.json', JSON.stringify(backup));
  }
  static async readBackup(context: common.UIAbilityContext): Promise<Backup | undefined> {
    const options = new picker.DocumentSelectOptions(); options.maxSelectNumber = 1; options.fileSuffixFilters = ['.json'];
    const uris = await new picker.DocumentViewPicker(context).select(options); if (!uris.length) return undefined;
    const file = await fileIo.open(uris[0], fileIo.OpenMode.READ_ONLY);
    try {
      const size = (await fileIo.stat(file.fd)).size; if (size > 32 * 1024 * 1024) throw new Error('BACKUP_TOO_LARGE');
      const text = await fileIo.readText(uris[0]); const backup = JSON.parse(text) as Backup;
      if (backup.version !== 1 || !backup.settings || !backup.blocks || !Array.isArray(backup.history)) throw new Error('INVALID_BACKUP');
      if (backup.owner !== Client.shared.userId()) throw new Error('ACCOUNT_MISMATCH');
      return backup;
    } finally { await fileIo.close(file); }
  }
  static async restore(backup: Backup): Promise<void> {
    const values: Record<string, string> = {};
    for (const section of ['general', 'appearance', 'network', 'browsing', 'search', 'history', 'privacy', 'reader', 'ai', 'download']) {
      for (const item of settingItems(section)) {
        const value = backup.settings[item.key];
        if (item.key !== 'aiApiKey' && typeof value === 'string') values[item.key] = value;
      }
    }
    await SettingsStore.shared.setMany(values);
    for (const kind of ['users', 'tags', 'artworks', 'novels']) {
      const values = backup.blocks[kind]; if (!Array.isArray(values)) continue;
      for (const value of Client.shared.blockedEntries(kind)) await Client.shared.setBlocked(kind, value, false);
      for (const value of values) if (typeof value === 'string') await Client.shared.setBlocked(kind, value, true);
    }
    await HistoryStore.shared.replace(backup.owner, backup.history);
  }
}
