import { Artwork, MangaContext, WorkSeries } from '../model/Models';
import { Client } from '../services/Client';

@Component
export struct ArtworkSeries {
  @Prop artwork: Artwork;
  onSeries: (series: WorkSeries) => void = () => {};
  onOpen: (item: Artwork) => void = () => {};
  @State private context: MangaContext | undefined = undefined;
  @State private loading: boolean = false;
  @State private failed: boolean = false;
  private generation: number = 0;
  aboutToAppear(): void { this.load(); }
  aboutToDisappear(): void { ++this.generation; }
  private async load(): Promise<void> {
    const generation = ++this.generation; this.loading = true; this.failed = false;
    try { const context = await Client.shared.mangaContext(this.artwork.id); if (generation === this.generation) this.context = context; }
    catch (_) { if (generation === this.generation) this.failed = true; }
    finally { if (generation === this.generation) this.loading = false; }
  }
  build() {
    Column({ space: 12 }) {
      Text(this.context?.title || this.artwork.series?.title || '').fontWeight(FontWeight.Medium).width('100%')
      if (this.context?.order) { Text('#' + this.context?.order.toString()).fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%') }
      Button($r('app.string.reading_manga_view_directory')).buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => { if (this.artwork.series) this.onSeries(this.artwork.series); })
      if (this.context?.prev || this.context?.next) {
        Row({ space: 8 }) {
          Button($r('app.string.reading_manga_previous')).layoutWeight(1).enabled(!!this.context?.prev)
            .onClick(() => { if (this.context?.prev) this.onOpen(this.context.prev); })
          Button($r('app.string.reading_manga_next')).layoutWeight(1).enabled(!!this.context?.next)
            .onClick(() => { if (this.context?.next) this.onOpen(this.context.next); })
        }.width('100%')
      }
      if (this.loading) { LoadingProgress().width(24).height(24) }
      if (this.failed) { Button($r('app.string.retry')).onClick(() => this.load()) }
    }.width('100%').padding(16).borderRadius(20).backgroundColor($r('sys.color.ohos_id_color_component_normal')).alignItems(HorizontalAlign.Start)
  }
}
