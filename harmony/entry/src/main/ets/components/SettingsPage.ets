import { HdsNavDestination } from '@kit.UIDesignKit';
import { SettingItem, SettingOption, settingItems, settingsTitle } from '../model/SettingsCatalog';
import { SettingsStore } from '../services/SettingsStore';
import { Vault } from '../services/Vault';
import { Client } from '../services/Client';
import { glassTitle } from './NativeStyle';

@Component
export struct SettingsPage {
  section: string = '';
  onNavigate: (section: string) => void = () => {};
  onAction: (action: string) => void = () => {};
  @State private values: Record<string, string> = {};
  @State private editing: boolean = false;
  @State private edited: string = '';
  @State private field: SettingItem = { key: '', title: '', type: 'text', fallback: '' };
  @State private busy: boolean = false;
  aboutToAppear(): void { this.load(); }
  private label(value: ResourceStr): string {
    if (typeof value === 'string') return value;
    return this.getUIContext().getHostContext()?.resourceManager.getStringSync(value.id) ?? '';
  }
  private load(): void {
    const values: Record<string, string> = {};
    settingItems(this.section || 'general').forEach((item: SettingItem) => { values[item.key] = SettingsStore.shared.text(item.key, item.fallback); });
    this.values = values;
  }
  private choose(item: SettingItem, value: string): void {
    if (item.key !== 'aiProvider' || this.values[item.key] === value) { this.change(item, value); return; }
    const label = item.options?.find((option: SettingOption) => option.value === value)?.label ?? value;
    this.getUIContext().showAlertDialog({ title: item.title, message: $r('app.string.ai_provider_change_message', this.label(label)),
      primaryButton: { value: $r('app.string.cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.confirm'), action: () => { this.provider(value); } } });
  }
  private async provider(value: string): Promise<void> {
    this.busy = true;
    try {
      await Vault.clearNamed('ai-key');
      const values: Record<string, string> = {};
      values['aiProvider'] = value; values['aiEndpoint'] = value === 'claude' ? 'https://api.anthropic.com' :
        value === 'gemini' ? 'https://generativelanguage.googleapis.com' : 'https://api.openai.com/v1';
      values['aiModel'] = ''; values['aiExtraBody'] = ''; await SettingsStore.shared.setMany(values);
      this.load();
    } catch (_) { this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
    finally { this.busy = false; }
  }
  private async change(item: SettingItem, value: string): Promise<void> {
    this.busy = true;
    try {
      if (item.type === 'number' && (!Number.isInteger(Number(value)) || Number(value) < (item.min ?? 0) || Number(value) > (item.max ?? 0))) throw new Error('INVALID_NUMBER');
      if (item.key === 'fileNameFormat' && (!value.trim() || value.length > 200)) throw new Error('INVALID_FORMAT');
      if ((item.key === 'imageHost' || item.key === 'appApiProxyHost') && value && !/^[a-zA-Z0-9.-]+$/.test(value)) throw new Error('INVALID_HOST');
      if (item.key === 'aiExtraBody' && value && (typeof JSON.parse(value) !== 'object' || Array.isArray(JSON.parse(value)))) throw new Error('INVALID_JSON');
      if (item.key === 'aiEndpoint' && !/^https:\/\/[^/@\s]+(?:\/[^\s]*)?$/.test(value)) throw new Error('INVALID_ENDPOINT');
      if (item.key === 'aiApiKey') await Vault.saveNamed('ai-key', value);
      else await SettingsStore.shared.set(item.key, value);
      this.load(); this.editing = false;
    } catch (_) { this.getUIContext().getPromptAction().showToast({ message: $r('app.string.settings_invalid_value') }); }
    finally { this.busy = false; }
  }
  private async edit(item: SettingItem): Promise<void> {
    this.field = item;
    this.edited = item.key === 'aiApiKey' ? await Vault.readNamed('ai-key') : this.values[item.key] ?? item.fallback;
    this.editing = true;
  }
  @Builder
  heading(title: ResourceStr) {
    Text(title).fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
      .width('100%').padding({ left: 16, top: 12, bottom: 4 })
  }
  @Builder
  navigation(section: string) {
    Row({ space: 12 }) {
      Text(settingsTitle(section)).layoutWeight(1)
      SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(14).fontColor([$r('sys.color.ohos_id_color_text_secondary')])
    }.padding(20).width('100%').onClick(() => this.onNavigate(section)).focusable(true).accessibilityGroup(true)
  }
  @Builder
  action(title: ResourceStr, action: string) {
    Button(title, { type: ButtonType.Normal }).buttonStyle(ButtonStyleMode.TEXTUAL).width('100%').padding(16)
      .onClick(() => this.onAction(action))
  }
  @Builder
  row(item: SettingItem) {
    Row({ space: 16 }) {
      Column({ space: 6 }) {
        Text(item.title).fontSize($r('sys.float.ohos_id_text_size_body1')).width('100%')
        if (item.description) { Text(item.description).fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%') }
        if (item.type === 'number' || item.type === 'text') {
          Text(item.key === 'aiApiKey' ? '••••••••' : this.values[item.key] || item.fallback || $r('app.string.ai_not_set'))
            .fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary')).maxLines(3).width('100%')
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      if (item.type === 'toggle') {
        Toggle({ type: ToggleType.Switch, isOn: this.values[item.key] === 'true' }).enabled(!this.busy)
          .accessibilityText(this.label(item.title)).onChange((value: boolean) => { this.change(item, value ? 'true' : 'false'); })
      } else if (item.type === 'choice') {
        Select((item.options ?? []).map((option: SettingOption): SelectOption => { return { value: option.label }; }))
          .selected((item.options ?? []).findIndex((option: SettingOption) => option.value === this.values[item.key]))
          .value(item.options?.find((option: SettingOption) => option.value === this.values[item.key])?.label ?? '')
          .constraintSize({ maxWidth: '52%' }).enabled(!this.busy).accessibilityText(this.label(item.title))
          .onSelect((index: number) => { const option = item.options?.[index]; if (option) this.choose(item, option.value); })
      } else { SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(14) }
    }.padding(20).width('100%').onClick(() => { if (item.type === 'text' || item.type === 'number') this.edit(item); })
  }
  @Builder
  editor() {
    Column({ space: 16 }) {
      Text(this.field.title).fontSize($r('sys.float.ohos_id_text_size_headline6')).fontWeight(FontWeight.Bold).width('100%')
      TextInput({ text: this.edited }).type(this.field.key === 'aiApiKey' ? InputType.Password : InputType.Normal)
        .onChange((value: string) => { this.edited = value; }).width('100%').maxLength(this.field.key === 'aiExtraBody' ? 8000 : 1024)
      if (this.field.key === 'fileNameFormat') {
        Text('{illust_id} · {index} · {title} · {user_id} · {user_name}').copyOption(CopyOptions.InApp)
        Text(this.edited.replace(/\{illust_id\}/g, '12345678').replace(/\{index\}/g, '0').replace(/\{title\}/g, 'Artwork')
          .replace(/\{user_id\}/g, '1234567').replace(/\{user_name\}/g, 'Artist') + '.png').width('100%')
        Button($r('app.string.file_name_format_reset')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => { this.edited = '{illust_id}_p{index}'; })
      }
      if (this.field.type === 'number') {
        Text((this.field.min ?? 0).toString() + ' – ' + (this.field.max ?? 0).toString()).fontColor($r('sys.color.ohos_id_color_text_secondary'))
        Slider({ value: Number(this.edited), min: this.field.min ?? 0, max: this.field.max ?? 100, step: 1 })
          .onChange((value: number) => { this.edited = value.toString(); }).width('100%')
      }
      Button($r('app.string.confirm')).width('100%').enabled(!this.busy).onClick(() => { this.change(this.field, this.edited.trim()); })
    }.padding(24).width('100%')
  }
  build() {
    HdsNavDestination() {
      List({ space: 16 }) {
        if (!this.section) {
          ListItem() { this.heading($r('app.string.settings_section_general')) }
          ListItemGroup({ style: ListItemGroupStyle.CARD }) {
            ForEach(settingItems('general'), (item: SettingItem) => { ListItem() { this.row(item) } }, (item: SettingItem) => item.key)
            ListItem() { this.navigation('appearance') }
            ListItem() { this.navigation('network') }
          }
          ListItem() { this.heading($r('app.string.settings_section_content')) }
          ListItemGroup({ style: ListItemGroupStyle.CARD }) {
            ForEach(['browsing', 'search', 'history', 'privacy', 'block', 'reader', 'ai'], (section: string) => {
              ListItem() { this.navigation(section) }
            }, (section: string) => section)
          }
          ListItem() { this.heading($r('app.string.settings_section_app')) }
          ListItemGroup({ style: ListItemGroupStyle.CARD }) {
            ListItem() { this.navigation('download') }
            ListItem() { this.navigation('data') }
          }
          ListItem() { this.heading($r('app.string.settings_section_account')) }
          ListItemGroup({ style: ListItemGroupStyle.CARD }) {
            ListItem() { this.action($r('app.string.export_token'), 'exportToken') }
            ListItem() { this.navigation('accounts') }
            if (Client.shared.signedIn()) { ListItem() { this.action($r('app.string.sign_out'), 'logout') } }
          }
        } else {
          ListItemGroup({ style: ListItemGroupStyle.CARD }) {
            ForEach(settingItems(this.section), (item: SettingItem) => { ListItem() { this.row(item) } }, (item: SettingItem) => item.key)
          }
          if (this.section === 'download') {
            ListItem() { Text($r('app.string.original_download_description')).padding(16).fontColor($r('sys.color.ohos_id_color_text_secondary')) }
            ListItem() { this.action($r('app.string.downloads_title'), 'downloads') }
          } else if (this.section === 'history') {
            ListItem() { this.action($r('app.string.history_setting'), 'history') }
            ListItem() { this.action($r('app.string.clear_local_history'), 'clearHistory') }
          } else if (this.section === 'block') {
            ListItem() { this.action($r('app.string.cloud_mute_title'), 'cloudMutes') }
            ListItem() { this.action($r('app.string.block_user'), 'blockedUsers') }
            ListItem() { this.action($r('app.string.block_tags'), 'blockedTags') }
            ListItem() { this.action($r('app.string.block_illust'), 'blockedArtworks') }
            ListItem() { this.action($r('app.string.block_novel'), 'blockedNovels') }
          } else if (this.section === 'data') {
            ListItem() { this.action($r('app.string.export_data'), 'exportData') }
            ListItem() { this.action($r('app.string.import_data'), 'importData') }
            ListItem() { this.action($r('app.string.clear_cache'), 'clearCache') }
          } else if (this.section === 'accounts') {
            ListItem() { this.action($r('app.string.add_account'), 'addAccount') }
            ListItem() { this.action($r('app.string.switch_account'), 'switchAccount') }
          } else if (this.section === 'network') {
            ListItem() { this.action($r('app.string.network_diagnostic_title'), 'networkDiagnostic') }
          } else if (this.section === 'ai') {
            ListItem() { this.action($r('app.string.ai_refresh_models'), 'aiModels') }
            ListItem() { this.action($r('app.string.ai_translation_data_title'), 'aiData') }
          }
        }
      }.width('100%').height('100%').padding({ left: 16, right: 16 }).contentStartOffset(16).contentEndOffset(32).clip(false)
        .bindSheet($$this.editing, this.editor, { height: SheetSize.FIT_CONTENT, showClose: true })
    }.titleBar(glassTitle(settingsTitle(this.section)))
  }
}
