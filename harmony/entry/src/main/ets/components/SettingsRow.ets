import { SettingIcon } from './SettingIcon';

@Component
export struct SettingsRow {
  title: Resource = $r('app.string.setting');
  icon: string = '';
  arrow: boolean = false;
  destructive: boolean = false;
  onActivate: () => void = () => {};
  build() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 12 }) {
        if (this.icon) { SettingIcon({ section: this.icon }) }
        Text(this.title).fontSize($r('sys.float.ohos_id_text_size_body1')).fontWeight(FontWeight.Normal)
          .fontColor(this.destructive ? $r('sys.color.ohos_id_color_warning') : $r('sys.color.ohos_id_color_text_primary'))
          .layoutWeight(1).textAlign(TextAlign.Start)
        if (this.arrow) {
          SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16).fontColor([$r('sys.color.ohos_id_color_text_tertiary')]).accessibilityLevel('no')
        }
      }.width('100%')
    }.buttonStyle(ButtonStyleMode.TEXTUAL).backgroundColor(Color.Transparent).borderRadius(12)
      .width('100%').constraintSize({ minHeight: 56 }).padding({ left: 12, right: 12, top: 12, bottom: 12 })
      .accessibilityText(this.title).onClick(this.onActivate)
  }
}
