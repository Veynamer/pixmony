@Component
export struct Caption {
  @Prop @Watch('convert') html: string = '';
  @State private text: string = '';
  private sequence: number = 0;
  aboutToAppear(): void { this.convert(); }
  aboutToDisappear(): void { ++this.sequence; }
  private async convert(): Promise<void> {
    const seq = ++this.sequence;
    try {
      const styled = await StyledString.fromHtml(this.html);
      if (seq === this.sequence) this.text = styled.getString();
    } catch (_) { if (seq === this.sequence) this.text = ''; }
  }
  build() {
    Text(this.text).fontSize($r('sys.float.ohos_id_text_size_body1'))
      .fontColor($r('sys.color.ohos_id_color_text_secondary')).copyOption(CopyOptions.InApp).width('100%')
  }
}
