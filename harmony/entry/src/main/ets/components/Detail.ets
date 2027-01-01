import { Artwork } from '../model/Models';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';
@Component
export struct Detail {
  @Prop item: Artwork;
  onBookmarkChanged: () => void = () => {};
  @State private artwork: Artwork | undefined = undefined;
  @State private busy: boolean = false;
  @State private failed: boolean = false;
  @State private selected: number = 0;
  aboutToAppear(): void { this.artwork = this.item; this.load(); }
  private async load(): Promise<void> {
    try {
      const page = await Client.shared.feed('detail', { id: this.item.id });
      if (page.items.length > 0) this.artwork = page.items[0];
    } catch (_) { this.failed = true; }
  }
  private async bookmark(): Promise<void> {
    if (this.busy || !this.artwork) return;
    this.busy = true; this.failed = false;
    try {
      await Client.shared.bookmark(this.artwork);
      const copy: Artwork = { id: this.artwork.id, title: this.artwork.title, author: this.artwork.author,
        userId: this.artwork.userId, preview: this.artwork.preview, pages: this.artwork.pages,
        bookmarked: !this.artwork.bookmarked, type: this.artwork.type, pageCount: this.artwork.pageCount };
      this.artwork = copy; this.onBookmarkChanged();
    } catch (_) { this.failed = true; }
    finally { this.busy = false; }
  }
  build() {
    NavDestination() {
      Column({ space: 16 }) {
        Text(this.artwork?.author ?? this.item.author).fontColor($r('sys.color.ohos_id_color_text_secondary'))
        if (this.artwork && this.artwork.pages.length > 0) {
          ArtworkImage({ src: this.artwork.pages[this.selected], large: true }).layoutWeight(1).width('100%')
          if (this.artwork.pages.length > 1) {
            Slider({ value: this.selected, min: 0, max: this.artwork.pages.length - 1, step: 1 })
              .onChange((value: number) => { this.selected = Math.round(value); })
              .accessibilityText($r('app.string.pages'))
            Text((this.selected + 1).toString() + ' / ' + this.artwork.pages.length.toString())
          }
        } else { Blank().layoutWeight(1) }
        if (this.artwork?.type === 'ugoira') { Text($r('app.string.unsupported')) }
        if (this.failed) { Text($r('app.string.request_failed')) }
        Button(this.artwork?.bookmarked ? $r('app.string.bookmark_remove') : $r('app.string.bookmark_add'))
          .enabled(!this.busy).onClick(() => this.bookmark())
      }.padding(16).width('100%').height('100%')
    }.title(this.item.title)
  }
}
