import { http } from '@kit.NetworkKit';
import { preferences } from '@kit.ArkData';
import { i18n } from '@kit.LocalizationKit';
import { SettingItem, SettingOption, settingItems } from '../model/SettingsCatalog';
import { common, ConfigurationConstant } from '@kit.AbilityKit';

export class SettingsStore {
  static readonly shared: SettingsStore = new SettingsStore();
  private storage?: preferences.Preferences;
  private context?: common.ApplicationContext;
  private writes: Promise<void> = Promise.resolve();
  private listeners: Set<() => void> = new Set();
  init(context: common.UIAbilityContext): void {
    this.storage = preferences.getPreferencesSync(context, { name: 'pixmony-settings' });
    this.context = context.getApplicationContext(); this.applyAppearance();
  }
  text(key: string, fallback: string = ''): string { return this.storage?.getSync(key, fallback) as string ?? fallback; }
  bool(key: string, fallback: boolean = false): boolean { return this.text(key, fallback ? 'true' : 'false') === 'true'; }
  number(key: string, fallback: number): number {
    const value = Number(this.text(key, fallback.toString())); return Number.isFinite(value) ? value : fallback;
  }
  proxy(): boolean | http.HttpProxy {
    const mode = this.text('proxyMode', 'system');
    return mode === 'http' ? { host: this.text('proxyHost', '127.0.0.1'), port: this.number('proxyPort', 7890), exclusionList: [] } : mode === 'system';
  }
  onChange(listener: () => void): void { this.listeners.add(listener); }
  offChange(listener: () => void): void { this.listeners.delete(listener); }
  private validate(key: string, value: string): void {
    if (key === 'aiApiKey') throw new Error('SECURE_STORAGE_REQUIRED');
    const sections = ['general', 'appearance', 'network', 'browsing', 'search', 'history', 'privacy', 'reader', 'ai', 'download'];
    let field: SettingItem | undefined = undefined;
    for (const section of sections) { const found = settingItems(section).find((item: SettingItem) => item.key === key); if (found) field = found; }
    if (!field) { if (key === 'downloadDirectory' && value.startsWith('file://')) return; throw new Error('UNKNOWN_SETTING'); }
    if (field.type === 'toggle' && value !== 'true' && value !== 'false') throw new Error('INVALID_BOOLEAN');
    if (field.type === 'choice' && !field.options?.some((option: SettingOption) => option.value === value)) throw new Error('INVALID_CHOICE');
    if (field.type === 'number' && (!Number.isInteger(Number(value)) || Number(value) < (field.min ?? 0) || Number(value) > (field.max ?? 0))) throw new Error('INVALID_NUMBER');
    if ((key === 'imageHost' || key === 'appApiProxyHost') && value && !/^[a-zA-Z0-9.-]+$/.test(value)) throw new Error('INVALID_HOST');
    if (key === 'imageHost' && !value) throw new Error('INVALID_HOST');
    if (key === 'dnsOverHttps' && value && !/^https:\/\/[^/@\s]+(?:\/[^\s]*)?$/.test(value)) throw new Error('INVALID_DOH');
    if (key === 'proxyHost' && !/^[a-zA-Z0-9.:-]+$/.test(value)) throw new Error('INVALID_PROXY');
    if (key === 'aiEndpoint' && !/^https:\/\/[^/@\s]+(?:\/[^\s]*)?$/.test(value)) throw new Error('INVALID_ENDPOINT');
    if (key === 'fileNameFormat' && (!value.trim() || value.length > 200)) throw new Error('INVALID_FORMAT');
    if (key === 'aiExtraBody' && value) { const parsed = JSON.parse(value) as Object; if (!parsed || Array.isArray(parsed) || typeof parsed !== 'object') throw new Error('INVALID_JSON'); }
    if (value.length > 8192) throw new Error('SETTING_TOO_LARGE');
  }
  async set(key: string, value: string): Promise<void> { const values: Record<string, string> = {}; values[key] = value; await this.setMany(values); }
  async setMany(values: Record<string, string>): Promise<void> {
    if (!this.storage) throw new Error('NO_SETTINGS');
    const keys = Object.keys(values); keys.forEach((key: string) => this.validate(key, values[key]));
    keys.forEach((key: string) => { this.storage?.putSync(key, values[key]); });
    if (keys.some((key: string) => key.startsWith('defaultSearch') || key === 'searchShowAi')) this.storage.putSync('searchDefaultsRevision', Date.now().toString());
    this.writes = this.writes.catch(() => {}).then(() => this.storage?.flush()); await this.writes;
    if (keys.includes('theme') || keys.includes('language')) this.applyAppearance();
    this.listeners.forEach((listener: () => void) => listener());
  }
  private applyAppearance(): void {
    const theme = this.text('theme', 'system');
    this.context?.setColorMode(theme === 'dark' ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK :
      theme === 'light' ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT : ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    this.context?.setLanguage(this.text('language') || i18n.System.getSystemLanguage());
  }
}
