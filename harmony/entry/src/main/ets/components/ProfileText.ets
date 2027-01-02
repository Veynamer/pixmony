export interface ProfileTextPart { text: string; url: string; }

export function profileLink(value: string): string {
  const url = value.trim();
  const absolute = url.startsWith('//') ? 'https:' + url : url.startsWith('/') ? 'https://www.pixiv.net' + url : url;
  return /^https?:\/\/[^\s/?#@]+(?:[/?#]\S*)?$/i.test(absolute) ? absolute : '';
}

@Component
export struct ProfileText {
  @Prop @Watch('convert') value: string = '';
  @Prop preview: boolean = false;
  @Prop full: boolean = false;
  onLink: (url: string) => void = () => {};
  onDetails: () => void = () => {};
  @State private parts: ProfileTextPart[] = [];
  @State private expanded: boolean = false;
  private sequence: number = 0;
  aboutToAppear(): void { this.convert(); }
  aboutToDisappear(): void { ++this.sequence; }
  private async convert(): Promise<void> {
    const sequence = ++this.sequence;
    let text = this.value.replace(/\r\n/g, '\n');
    const links: ProfileTextPart[] = [];
    if (/<\/?[a-z][^>]*>/i.test(text)) {
      const anchors = text.match(/<a\b[^>]*href\s*=\s*["'][^"']*["'][^>]*>[\s\S]*?<\/a>/gi) ?? [];
      for (const anchor of anchors) {
        const href = /href\s*=\s*["']([^"']*)["']/i.exec(anchor);
        const styled = await StyledString.fromHtml(anchor);
        if (href && profileLink(href[1])) links.push({ text: styled.getString(), url: profileLink(href[1]) });
      }
      text = (await StyledString.fromHtml(text)).getString();
    }
    if (sequence !== this.sequence) return;
    if (this.preview) {
      this.parts = [{ text: text.replace(/\s*[\r\n]\s*/g, ' ').trim(), url: '' }]; return;
    }
    // 先保留 HTML 链接，再识别纯文本网址；Unicode 标点不能被吞进地址。
    const parts: ProfileTextPart[] = [];
    let offset = 0;
    while (offset < text.length) {
      let start = text.length; let length = 0; let url = '';
      const match = /https?:\/\/[^\s<>"'“”‘’「」『』（）［］｛｝〈〉《》【】＜＞＂＇，。！？；：、]+/i.exec(text.substring(offset));
      if (match) { start = offset + match.index; length = match[0].replace(/[.,!?;:]+$/, '').length; url = match[0].substring(0, length); }
      for (const link of links) {
        const index = text.indexOf(link.text, offset);
        if (link.text && index >= offset && index <= start) { start = index; length = link.text.length; url = link.url; }
      }
      if (start > offset) parts.push({ text: text.substring(offset, start), url: '' });
      if (!length) break;
      parts.push({ text: text.substring(start, start + length), url: profileLink(url) }); offset = start + length;
    }
    this.parts = parts;
  }
  build() {
    Column({ space: 4 }) {
      Text() {
        ForEach(this.parts, (part: ProfileTextPart) => {
          Span(part.text).fontColor(part.url ? $r('sys.color.ohos_id_color_text_primary_activated') : $r('sys.color.ohos_id_color_text_secondary'))
            .onClick(() => { if (this.preview) this.onDetails(); else if (part.url) this.onLink(part.url); })
        })
      }.width('100%').maxLines(this.full ? 2147483647 : this.preview ? 3 : this.expanded ? 2147483647 : 8)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).copyOption(this.preview ? CopyOptions.None : CopyOptions.InApp)
        .onClick(() => { if (this.preview) this.onDetails(); })
      if (!this.full && !this.preview && this.value.length > 160) {
        Button(this.expanded ? $r('app.string.profile_collapse') : $r('app.string.profile_expand'))
          .buttonStyle(ButtonStyleMode.TEXTUAL).align(Alignment.End)
          .onClick(() => this.getUIContext().animateTo({ duration: 220, curve: Curve.EaseInOut }, () => { this.expanded = !this.expanded; }))
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
}
