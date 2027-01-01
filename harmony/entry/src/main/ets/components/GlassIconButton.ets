@Component
export struct GlassIconButton {
  @Prop glyph: Resource = $r('sys.symbol.heart');
  @Prop label: Resource = $r('app.string.more_actions');
  @Prop marked: boolean = false;
  @Prop working: boolean = false;
  @Prop available: boolean = true;
  @Prop buttonSize: number = 48;
  @Prop glass: boolean = true;
  onAction: () => void = () => {};

  build() {
    Button({ type: ButtonType.Normal }) {
      if (this.working) { LoadingProgress().width(24).height(24) }
      else {
        SymbolGlyph(this.glyph).fontSize(24).fontColor([this.marked ?
          $r('sys.color.ohos_id_color_text_primary_activated') : $r('sys.color.ohos_id_color_text_primary')])
      }
    }.width(this.buttonSize).height(this.buttonSize).borderRadius(this.buttonSize === 48 ? 24 : 20)
      .backgroundColor(Color.Transparent).backgroundBlurStyle(this.glass ? BlurStyle.COMPONENT_THICK : BlurStyle.NONE)
      .enabled(this.available && !this.working).accessibilityText(this.label).onClick(this.onAction)
  }
}
