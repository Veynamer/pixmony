import { SettingItem, SettingOption } from '../model/SettingsCatalog';

@Component
export struct SettingControl {
  @Prop item: SettingItem;
  @Prop value: string = '';
  onValue: (value: string) => void = () => {};
  onEdit: () => void = () => {};
  private options: SelectOption[] = [];
  private accessibleTitle: string = '';
  aboutToAppear(): void {
    this.options = (this.item.options ?? []).map((option: SettingOption): SelectOption => { return { value: option.label }; });
    this.accessibleTitle = typeof this.item.title === 'string' ? this.item.title :
      this.getUIContext().getHostContext()?.resourceManager.getStringSync(this.item.title.id) ?? '';
  }
  private select(value: string): void { if (value !== this.value) this.onValue(value); }
  build() {
    Row({ space: 16 }) {
      Column({ space: 6 }) {
        Text(this.item.title).fontSize($r('sys.float.ohos_id_text_size_body1')).width('100%')
        if (this.item.description) {
          Text(this.item.description).fontSize($r('sys.float.ohos_id_text_size_body2'))
            .fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%')
        }
        if (this.item.type === 'number' || this.item.type === 'text') {
          Text(this.item.key === 'aiApiKey' ? '••••••••' : this.value || this.item.fallback || $r('app.string.ai_not_set'))
            .fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary')).maxLines(3).width('100%')
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start).renderGroup(true)
      if (this.item.type === 'toggle') {
        Toggle({ type: ToggleType.Switch, isOn: this.value === 'true' }).accessibilityText(this.accessibleTitle)
          .onChange((value: boolean) => this.select(value ? 'true' : 'false'))
      } else if (this.item.type === 'choice') {
        Select(this.options).selected((this.item.options ?? []).findIndex((option: SettingOption) => option.value === this.value))
          .value(this.item.options?.find((option: SettingOption) => option.value === this.value)?.label ?? '')
          .constraintSize({ maxWidth: '52%' }).accessibilityText(this.accessibleTitle)
          .onSelect((index: number) => { const option = this.item.options?.[index]; if (option) this.select(option.value); })
      } else { SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(14) }
    }.padding(20).width('100%').onClick(() => { if (this.item.type === 'text' || this.item.type === 'number') this.onEdit(); })
  }
}
