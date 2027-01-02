import { Novel, WorkSeries } from '../model/Models';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';
import { GlassIconButton } from './GlassIconButton';

@Component
export struct NovelPreviewCard {
  @Prop novel: Novel;
  @Prop @Watch('sync') epoch: number = 0;
  @Prop showAuthor: boolean = true;
  onOpen: (novel: Novel) => void = () => {};
  onSeries: (series: WorkSeries) => void = () => {};
  @State private bookmarked: boolean = false;
  @State private busy: boolean = false;
  private sequence: number = 0;
  aboutToAppear(): void { this.sync(); }
  aboutToDisappear(): void { ++this.sequence; }
  private sync(): void { this.bookmarked = Client.shared.novelBookmarked(this.novel); }
  private async bookmark(): Promise<void> {
    if (this.busy) return;
    const sequence = this.sequence; this.busy = true;
    try { await Client.shared.bookmarkNovel(this.novel); if (sequence === this.sequence) this.sync(); }
    catch (_) { if (sequence === this.sequence) this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
    finally { if (sequence === this.sequence) this.busy = false; }
  }
  build() {
    Row({ space: 12 }) {
      ArtworkImage({ src: this.novel.preview }).width(64).height(96).borderRadius(12).clip(true)
        .onClick(() => this.onOpen(this.novel)).accessibilityText(this.novel.title)
      Column({ space: 8 }) {
        Text(this.novel.title).fontWeight(FontWeight.Medium).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .onClick(() => this.onOpen(this.novel))
        if (this.showAuthor) {
          Text(this.novel.author).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }
        if (this.novel.series) {
          Button(this.novel.series.title).buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => { if (this.novel.series) this.onSeries(this.novel.series); })
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      if (this.busy) { LoadingProgress().width(40).height(40) }
      else {
        GlassIconButton({ glyph: this.bookmarked ? $r('sys.symbol.heart_fill') : $r('sys.symbol.heart'),
          label: this.bookmarked ? $r('app.string.bookmark_remove') : $r('app.string.bookmark_add'),
          marked: this.bookmarked, buttonSize: 40, onAction: () => this.bookmark() })
      }
    }.width('100%').padding(12).borderRadius(20).backgroundColor($r('sys.color.ohos_id_color_component_normal'))
  }
}
