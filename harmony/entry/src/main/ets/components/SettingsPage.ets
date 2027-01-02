import { HdsNavDestination, HdsNavigationTitleBarOptions, TitleSize } from '@kit.UIDesignKit';
import { SettingItem, SettingOption, settingItems, settingsTitle } from '../model/SettingsCatalog';
import { SettingGroup, SettingAction, settingGroups, settingActions } from '../model/SettingsLayout';
import { SettingsStore } from '../services/SettingsStore';
import { Vault } from '../services/Vault';
import { Client } from '../services/Client';
import { SettingControl } from './SettingControl';
import { SettingsRow } from './SettingsRow';
import { glassTitle } from './NativeStyle';

@Component
export struct SettingsPage {
  section: string = '';
  onNavigate: (section: string) => void = () => {};
  onAction: (action: string) => void = () => {};
  @State private values: Record<string, string> = {};
  @State private editing: boolean = false;
  @State private edited: string = '';
  @State private field: SettingItem = { key: '', title: $r('app.string.setting'), type: 'text', fallback: '' };
  @State private busy: boolean = false;
  private items: SettingItem[] = [];
  private groups: SettingGroup[] = [];
  private actions: SettingAction[] = [];
  private sections: string[] = ['browsing', 'search', 'history', 'privacy', 'block', 'reader', 'ai'];
  aboutToAppear(): void {
    this.items = settingItems(this.section || 'general');
    this.groups = settingGroups(this.section, this.items); this.actions = settingActions(this.section); this.load();
  }
  private titleBar(): HdsNavigationTitleBarOptions {
    const options = glassTitle(settingsTitle(this.section));
    if (!this.section) options.content = { title: { mainTitle: settingsTitle(''), mainTitleSize: TitleSize.TITLE_ML } };
    return options;
  }
  private label(value: ResourceStr): string {
    if (typeof value === 'string') return value;
    return this.getUIContext().getHostContext()?.resourceManager.getStringSync(value.id) ?? '';
  }
  private load(): void {
    const values: Record<string, string> = {};
    this.items.forEach((item: SettingItem) => { values[item.key] = SettingsStore.shared.text(item.key, item.fallback); });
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
    if (item.key !== 'aiApiKey' && value === SettingsStore.shared.text(item.key, item.fallback)) return;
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
  @Styles
  card() {
    .margin({ left: 16, right: 16 }).borderRadius(20).clip(true)
  }
  @Styles
  cardItem() {
    .height(undefined).padding(0)
  }
  @Builder
  description(text: ResourceStr) {
    Text(text).fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
      .width('100%').padding({ left: 32, right: 32, bottom: 8 })
  }
  @Builder
  navigation(section: string) {
    SettingsRow({ title: settingsTitle(section), icon: section, arrow: true, onActivate: () => this.onNavigate(section) })
  }
  @Builder
  row(item: SettingItem) {
    SettingControl({ item: item, value: this.values[item.key] ?? item.fallback, icon: this.section ? '' : 'language',
      onValue: (value: string) => this.choose(item, value), onEdit: () => { this.edit(item); } })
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
      List({ space: 12 }) {
        if (!this.section) {
          ListItemGroup({ style: ListItemGroupStyle.CARD }) {
            ForEach(this.items, (item: SettingItem) => {
              ListItem({ style: ListItemStyle.CARD }) { this.row(item) }.cardItem()
            }, (item: SettingItem) => item.key)
            ListItem({ style: ListItemStyle.CARD }) { this.navigation('appearance') }.cardItem()
            ListItem({ style: ListItemStyle.CARD }) { this.navigation('network') }.cardItem()
          }.card().divider({ strokeWidth: 0.5, color: $r('sys.color.ohos_id_color_list_separator'), startMargin: 56, endMargin: 12 })
          ListItemGroup({ style: ListItemGroupStyle.CARD }) {
            ForEach(this.sections, (section: string) => {
              ListItem({ style: ListItemStyle.CARD }) { this.navigation(section) }.cardItem()
            }, (section: string) => section)
          }.card().divider({ strokeWidth: 0.5, color: $r('sys.color.ohos_id_color_list_separator'), startMargin: 56, endMargin: 12 })
          ListItemGroup({ style: ListItemGroupStyle.CARD }) {
            ListItem({ style: ListItemStyle.CARD }) { this.navigation('download') }.cardItem()
            ListItem({ style: ListItemStyle.CARD }) { this.navigation('data') }.cardItem()
          }.card().divider({ strokeWidth: 0.5, color: $r('sys.color.ohos_id_color_list_separator'), startMargin: 56, endMargin: 12 })
          ListItemGroup({ style: ListItemGroupStyle.CARD }) {
            ListItem({ style: ListItemStyle.CARD }) {
              SettingsRow({ title: $r('app.string.export_token'), icon: 'exportToken', onActivate: () => this.onAction('exportToken') })
            }.cardItem()
            ListItem({ style: ListItemStyle.CARD }) { this.navigation('accounts') }.cardItem()
          }.card().divider({ strokeWidth: 0.5, color: $r('sys.color.ohos_id_color_list_separator'), startMargin: 56, endMargin: 12 })
          if (Client.shared.signedIn()) {
            ListItemGroup({ style: ListItemGroupStyle.CARD }) {
              ListItem({ style: ListItemStyle.CARD }) {
                SettingsRow({ title: $r('app.string.sign_out'), destructive: true, onActivate: () => this.onAction('logout') })
              }.cardItem()
            }.card()
          }
        } else {
          ForEach(this.groups, (group: SettingGroup) => {
            ListItemGroup({ style: ListItemGroupStyle.CARD }) {
              ForEach(group.items, (item: SettingItem) => {
                ListItem({ style: ListItemStyle.CARD }) { this.row(item) }.cardItem()
              }, (item: SettingItem) => item.key)
            }.card().divider({ strokeWidth: 0.5, color: $r('sys.color.ohos_id_color_list_separator'), startMargin: 12, endMargin: 12 })
            if (group.description) { ListItem() { this.description(group.description) } }
          }, (group: SettingGroup) => group.key)
          if (this.actions.length) {
            ListItemGroup({ style: ListItemGroupStyle.CARD }) {
              ForEach(this.actions, (action: SettingAction) => {
                ListItem({ style: ListItemStyle.CARD }) {
                  SettingsRow({ title: action.title, arrow: action.arrow ?? false, destructive: action.destructive ?? false,
                    onActivate: () => this.onAction(action.key) })
                }.cardItem()
              }, (action: SettingAction) => action.key)
            }.card().divider({ strokeWidth: 0.5, color: $r('sys.color.ohos_id_color_list_separator'), startMargin: 12, endMargin: 12 })
          }
        }
      }.width('100%').height('100%').cachedCount(2).contentStartOffset(12).contentEndOffset(32).clip(false)
        .bindSheet($$this.editing, this.editor, { height: SheetSize.FIT_CONTENT, showClose: true })
    }.titleBar(this.titleBar()).backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }
}
