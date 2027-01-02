import { TextModifier } from '@kit.ArkUI';
import { SettingItem, SettingOption } from '../model/SettingsCatalog';
import { SettingIcon } from './SettingIcon';

@Component
export struct SettingControl {
  @Prop item: SettingItem;
  @Prop value: string = '';
  icon: string = '';
  onValue: (value: string) => void = () => {};
  onEdit: () => void = () => {};
  private options: SelectOption[] = [];
  private selectedText: TextModifier = new TextModifier();
  aboutToAppear(): void {
    this.options = (this.item.options ?? []).map((option: SettingOption): SelectOption => { return { value: option.label }; });
    this.selectedText.fontSize($r('sys.float.ohos_id_text_size_body1')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
      .layoutWeight(1).maxLines(3).textAlign(TextAlign.End).wordBreak(WordBreak.NORMAL);
  }
  private select(value: string): void { if (value !== this.value) this.onValue(value); }
  build() {
    Row({ space: 12 }) {
      if (this.icon) { SettingIcon({ section: this.icon }) }
      Column({ space: 4 }) {
        Text(this.item.title).fontSize($r('sys.float.ohos_id_text_size_body1'))
          .fontColor($r('sys.color.ohos_id_color_text_primary')).width('100%')
        if (this.item.type === 'text') {
          Text(this.item.key === 'aiApiKey' ? '••••••••' : this.value || this.item.fallback || $r('app.string.ai_not_set'))
            .fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary')).maxLines(3).width('100%')
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start).renderGroup(true)
      if (this.item.type === 'toggle') {
        // 子控件保留独立单击识别，不拦截列表滚动所需的触摸事件。
        Toggle({ type: ToggleType.Switch, isOn: this.value === 'true' }).accessibilityText(this.item.title)
          .onChange((value: boolean) => this.select(value ? 'true' : 'false'))
          .onClick(() => {})
      } else if (this.item.type === 'choice') {
        Select(this.options).selected((this.item.options ?? []).findIndex((option: SettingOption) => option.value === this.value))
          .value(this.item.options?.find((option: SettingOption) => option.value === this.value)?.label ?? '')
          .controlSize(ControlSize.SMALL)
          .textModifier(this.selectedText)
          .font({ size: $r('sys.float.ohos_id_text_size_body1') }).fontColor($r('sys.color.ohos_id_color_text_secondary'))
          .backgroundColor(Color.Transparent).padding(0).space(4).menuAlign(MenuAlignType.END)
          .menuBackgroundBlurStyle(BlurStyle.COMPONENT_ULTRA_THICK)
          .width('48%').accessibilityText(this.item.title)
          .onSelect((index: number) => { const option = this.item.options?.[index]; if (option) this.select(option.value); })
      } else {
        if (this.item.type === 'number') {
          Text(this.value || this.item.fallback).fontSize($r('sys.float.ohos_id_text_size_body1'))
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }
        SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16)
          .fontColor([$r('sys.color.ohos_id_color_text_tertiary')]).accessibilityLevel('no')
      }
    }.padding({ left: 12, right: 12, top: 8, bottom: 8 }).constraintSize({ minHeight: 48 }).width('100%')
      .onClick(() => {
        if (this.item.type === 'toggle') this.select(this.value === 'true' ? 'false' : 'true');
        else if (this.item.type === 'text' || this.item.type === 'number') this.onEdit();
      })
  }
}
