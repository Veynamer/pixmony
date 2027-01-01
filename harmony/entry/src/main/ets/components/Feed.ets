import { Artwork } from '../model/Models';
import { ArtworkSource } from '../model/ArtworkSource';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';

@Component
export struct Feed {
  @Prop operation: string = 'recommended';
  @Prop @Watch('invalidate') epoch: number = 0;
  @Prop @Watch('activate') active: boolean = true;
  @Prop @Watch('invalidate') word: string = '';
  onOpen: (item: Artwork) => void = () => {};
  @State private busy: boolean = false;
  @State private refreshing: boolean = false;
  @State private error: boolean = false;
  @State private count: number = 0;
  @State private next: string = '';
  @State private columns: string = '1fr 1fr';
  private rows: Artwork[] = [];
  private source: ArtworkSource = new ArtworkSource();
  private sequence: number = 0;

  aboutToAppear(): void { this.activate(); }
  aboutToDisappear(): void { ++this.sequence; this.busy = false; this.refreshing = false; }
  private activate(): void {
    if (this.active && this.count === 0 && !this.busy) this.load(false);
  }
  private invalidate(): void {
    ++this.sequence; this.busy = false; this.refreshing = false;
    this.rows = []; this.source.replace([]); this.count = 0; this.next = ''; this.error = false;
    this.activate();
  }
  private async load(append: boolean): Promise<void> {
    if (this.busy) return;
    if (!this.active || !Client.shared.signedIn() ||
      (this.operation === 'search' && this.word.trim().length === 0) || (append && !this.next)) {
      this.refreshing = false; return;
    }
    const seq = ++this.sequence;
    this.busy = true; this.error = false;
    try {
      const page = await Client.shared.feed(append ? 'next' : this.operation,
        { word: this.word.trim(), next: append ? this.next : undefined });
      if (seq !== this.sequence) return;
      const merged: Artwork[] = append ? this.rows.slice() : [];
      const ids = new Set<string>();
      merged.forEach((item: Artwork) => { ids.add(item.id); });
      page.items.forEach((item: Artwork) => { if (!ids.has(item.id)) { merged.push(item); ids.add(item.id); } });
      this.rows = merged; this.count = merged.length; this.next = page.next;
      this.source.replace(merged);
    } catch (_) { if (seq === this.sequence) this.error = true; }
    finally { if (seq === this.sequence) { this.busy = false; this.refreshing = false; } }
  }
  @Builder
  status() {
    if (!Client.shared.signedIn()) {
      Text($r('app.string.login_required')).fontColor($r('sys.color.ohos_id_color_text_secondary')).padding(16)
    } else if (this.busy && this.count === 0) {
      LoadingProgress().width(40).height(40).accessibilityText($r('app.string.load_more'))
    } else if (this.error) {
      Text($r('app.string.request_failed')).fontColor($r('sys.color.ohos_id_color_text_secondary')).padding(16)
      Button($r('app.string.retry')).onClick(() => this.load(this.count > 0))
    } else if (this.count === 0) {
      Text($r('app.string.empty')).fontColor($r('sys.color.ohos_id_color_text_secondary')).padding(16)
    }
  }
  build() {
    Column({ space: 8 }) {
      if (this.count === 0) { this.status() }
      Refresh({ refreshing: $$this.refreshing }) {
        Grid() {
          LazyForEach(this.source, (item: Artwork) => {
            GridItem() {
              Column({ space: 4 }) {
                ArtworkImage({ src: item.preview }).aspectRatio(1)
                Text(item.title).fontSize($r('sys.float.ohos_id_text_size_body1')).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                Text(item.author).fontSize($r('sys.float.ohos_id_text_size_body2'))
                  .fontColor($r('sys.color.ohos_id_color_text_secondary')).maxLines(1).width('100%')
              }.onClick(() => this.onOpen(item)).accessibilityGroup(true)
                .accessibilityText(item.title + ', ' + item.author).focusable(true)
            }
          }, (item: Artwork) => item.id)
        }.columnsTemplate(this.columns).columnsGap(8).rowsGap(16).cachedCount(2)
          .width('100%').height('100%')
          .onAreaChange((_old: Area, area: Area) => {
            const width = Number(area.width);
            this.columns = width >= 840 ? '1fr 1fr 1fr 1fr' : width >= 600 ? '1fr 1fr 1fr' : '1fr 1fr';
          })
      }.layoutWeight(1).onRefreshing(() => { this.load(false); })
      if (this.count > 0 && this.error) { this.status() }
      if (this.count > 0 && this.next && !this.error) {
        Button($r('app.string.load_more')).enabled(!this.busy).onClick(() => this.load(true))
      }
    }.width('100%').height('100%').padding({ top: 16, left: 16, right: 16, bottom: 96 })
  }
}
