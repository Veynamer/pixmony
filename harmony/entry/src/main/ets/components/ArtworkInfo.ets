import { LengthMetrics } from '@kit.ArkUI';
import { Artwork, SearchSuggestion } from '../model/Models';
import { ProfileText } from './ProfileText';

@Component
export struct ArtworkInfo {
  @Prop artwork: Artwork;
  onTag: (tag: string) => void = () => {};
  onLink: (url: string) => void = () => {};
  private date(): string {
    const date = new Date(this.artwork.created);
    return Number.isNaN(date.getTime()) ? this.artwork.created : date.toLocaleString();
  }
  private tags(): SearchSuggestion[] {
    return this.artwork.translatedTags ?? this.artwork.tags.map((name: string): SearchSuggestion => { return { name: name, translation: '' }; });
  }
  @Builder
  stat(icon: Resource, value: string, label: Resource) {
    Row({ space: 4 }) {
      SymbolGlyph(icon).fontSize(16).fontColor([$r('sys.color.ohos_id_color_text_secondary')])
      Text(value).fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
    }.accessibilityGroup(true).accessibilityDescription(label)
  }
  build() {
    Column({ space: 12 }) {
      Text(this.artwork.title).fontSize($r('sys.float.ohos_id_text_size_headline6')).fontWeight(FontWeight.Bold)
        .width('100%').copyOption(CopyOptions.InApp)
      Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(16), cross: LengthMetrics.vp(6) } }) {
        this.stat($r('sys.symbol.eye'), this.artwork.views.toString(), $r('app.string.views'))
        this.stat($r('sys.symbol.heart_fill'), this.artwork.bookmarks.toString(), $r('app.string.bookmarks'))
        this.stat($r('sys.symbol.calendar'), this.date(), $r('app.string.date'))
      }.width('100%')
      if (this.artwork.caption) { ProfileText({ value: this.artwork.caption, full: true, onLink: this.onLink }) }
      Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center, alignContent: FlexAlign.Start,
        space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
        ForEach(this.tags(), (tag: SearchSuggestion) => {
          Button({ type: ButtonType.Normal, controlSize: ControlSize.SMALL }) {
            Text() {
              Span('#' + tag.name).fontColor($r('sys.color.ohos_id_color_text_primary_activated'))
              if (tag.translation && tag.translation !== tag.name) {
                Span('  ' + tag.translation).fontColor($r('sys.color.ohos_id_color_text_secondary'))
              }
            }.fontSize($r('sys.float.ohos_id_text_size_body2')).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          }.padding({ left: 10, right: 10, top: 6, bottom: 6 }).constraintSize({ minHeight: 32, maxWidth: '100%' })
            .backgroundColor($r('sys.color.ohos_id_color_component_normal')).borderRadius(10).flexShrink(0).onClick(() => this.onTag(tag.name))
        }, (tag: SearchSuggestion) => tag.name)
      }.width('100%')
    }.padding({ left: 16, right: 16, top: 16 }).width('100%').alignItems(HorizontalAlign.Start)
  }
}
