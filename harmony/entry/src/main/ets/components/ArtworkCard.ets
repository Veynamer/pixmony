import { Artwork } from '../model/Models';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';

@Component
export struct ArtworkCard {
  @Prop @Watch('sync') item: Artwork;
  @Prop cardWidth: number = 160;
  @Prop compact: boolean = false;
  @Prop @Watch('sync') epoch: number = 0;
  @StorageLink('artworkRevision') @Watch('sync') private artworkRevision: number = 0;
  onOpen: (item: Artwork) => void = () => {};
  @State private bookmarked: boolean = false;
  @State private busy: boolean = false;
  private sequence: number = 0;

  aboutToAppear(): void { this.sync(); }
  aboutToDisappear(): void { ++this.sequence; }
  private sync(): void { ++this.sequence; this.bookmarked = Client.shared.bookmarked(this.item); this.busy = false; }
  private current(): Artwork {
    const copy = JSON.parse(JSON.stringify(this.item)) as Artwork;
    copy.bookmarked = this.bookmarked;
    copy.bookmarks = Math.max(0, this.item.bookmarks + (this.bookmarked === this.item.bookmarked ? 0 : this.bookmarked ? 1 : -1));
    return copy;
  }
  private async bookmark(): Promise<void> {
    if (this.busy) return;
    const seq = this.sequence;
    this.busy = true;
    try {
      await Client.shared.bookmark(this.current());
      if (seq === this.sequence) this.bookmarked = !this.bookmarked;
    } catch (_) {
      if (seq === this.sequence) this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') });
    } finally { if (seq === this.sequence) this.busy = false; }
  }
  @Builder
  bookmarkButton() {
    Button({ type: ButtonType.Circle }) {
      if (this.busy) { LoadingProgress().width(20).height(20) }
      else {
        SymbolGlyph(this.bookmarked ? $r('sys.symbol.heart_fill') : $r('sys.symbol.heart')).fontSize(22)
          .fontColor([this.bookmarked ? $r('sys.color.ohos_id_color_text_primary_activated') : $r('sys.color.ohos_id_color_text_secondary')])
      }
    }.width(40).height(40).backgroundColor(Color.Transparent)
      .backgroundBlurStyle(this.compact ? BlurStyle.COMPONENT_THICK : BlurStyle.NONE).enabled(!this.busy).onClick(() => this.bookmark())
      .accessibilityText(this.bookmarked ? $r('app.string.bookmark_remove') : $r('app.string.bookmark_add'))
  }
  build() {
    Column() {
      Stack({ alignContent: Alignment.TopStart }) {
        ArtworkImage({ src: this.item.preview })
          .width(this.cardWidth)
          .height(this.compact ? this.cardWidth : this.cardWidth / (this.item.width > 0 && this.item.height > 0 ? Math.max(0.5, Math.min(2, this.item.width / this.item.height)) : 1))
          .onClick(() => this.onOpen(this.current())).accessibilityText(this.item.title).focusable(true)
        if (this.item.pageCount > 1) {
          Text(this.item.pageCount.toString()).fontSize(12).padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .margin(8).borderRadius(12).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
        }
        if (this.compact) {
          Row() { Blank(); this.bookmarkButton() }.width('100%').padding(8).layoutGravity(LocalizedAlignment.BOTTOM)
        }
      }.width(this.cardWidth)
      if (!this.compact) {
        Row({ space: 4 }) {
          Column({ space: 4 }) {
            Text(this.item.title).fontSize($r('sys.float.ohos_id_text_size_body1')).fontWeight(FontWeight.Medium)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
            Text(this.item.author).fontSize($r('sys.float.ohos_id_text_size_body2'))
              .fontColor($r('sys.color.ohos_id_color_text_secondary')).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
          }.layoutWeight(1).onClick(() => this.onOpen(this.current())).focusable(true).accessibilityGroup(true)
          this.bookmarkButton()
        }.padding(12).width('100%')
      }
    }.width(this.cardWidth).backgroundColor($r('sys.color.ohos_id_color_component_normal')).borderRadius(20).clip(true)
  }
}
