import { Artwork, RequestArgs } from '../model/Models';
import { ArtworkSource } from '../model/ArtworkSource';
import { FeedModel, FeedState } from '../model/FeedModel';
import { SettingsStore } from '../services/SettingsStore';
import { Client } from '../services/Client';
import { ArtworkCard } from './ArtworkCard';
import { ArtworkNavigation } from '../model/ArtworkNavigation';

@Component
export struct Feed {
  @StorageLink('artworkRevision') @Watch('visibilityChanged') private artworkRevision: number = 0;
  private visibilityChanged(): void { this.model.retain((item: Artwork) => Client.shared.visibleArtwork(item)); }
  scroller: Scroller = new Scroller();
  @Prop @Watch('layoutGrid') gridRevision: number = 0;
  private viewportWidth: number = 0;
  private viewportHeight: number = 0;
  @Prop operation: string = 'recommended';
  @Prop @Watch('invalidate') epoch: number = 0;
  @Prop @Watch('activate') active: boolean = true;
  @Prop @Watch('invalidate') word: string = '';
  @Prop userId: string = '';
  @Prop artworkId: string = '';
  @Prop topInset: number = 16;
  @Prop bottomInset: number = 96;
  onOpen: (item: Artwork) => void = () => {};
  @State private busy: boolean = false;
  @State private refreshing: boolean = false;
  @State private error: boolean = false;
  @State private count: number = 0;
  @State private columns: string = '1fr 1fr';
  @State private cardWidth: number = 160;
  private source: ArtworkSource = new ArtworkSource();
  private rows: Artwork[] = [];
  private model: FeedModel = new FeedModel((operation: string, args: RequestArgs) => Client.shared.feed(operation, args),
    (state: FeedState) => {
      this.busy = state.busy; this.error = state.failed; this.count = state.items.length;
      if (this.rows !== state.items) { this.rows = state.items; this.source.replace(state.items); }
      if (!state.busy) this.refreshing = false;
    });

  aboutToAppear(): void { this.invalidate(); }
  aboutToDisappear(): void { this.model.dispose(); }
  private activate(): void {
    this.model.activate(this.active && Client.shared.signedIn() && (this.operation !== 'search' || this.word.trim().length > 0));
  }
  private invalidate(): void {
    this.model.activate(false);
    this.model.reset(this.operation, { word: this.word.trim(), userId: this.userId || undefined, id: this.artworkId || undefined });
    this.activate();
  }
  private layoutGrid(): void {
    const width = this.viewportWidth; if (width <= 0) return;
    const landscape = width > this.viewportHeight;
    const preferred = SettingsStore.shared.number(landscape ? 'spanCountLandscape' : 'spanCountPortrait', landscape ? -1 : 2);
    const count = preferred > 0 ? Math.max(2, Math.min(4, preferred)) : width >= 840 ? 4 : width >= 600 ? 3 : 2;
    this.columns = '1fr '.repeat(count).trim(); this.cardWidth = Math.max(1, (width - (count - 1) * 8) / count);
  }
  @Builder
  status() {
    if (!Client.shared.signedIn()) {
      Text($r('app.string.login_required')).fontColor($r('sys.color.ohos_id_color_text_secondary')).padding(16)
    } else if (this.busy && this.count === 0) {
      LoadingProgress().width(40).height(40).accessibilityText($r('app.string.loading'))
    } else if (this.error) {
      Text($r('app.string.request_failed')).fontColor($r('sys.color.ohos_id_color_text_secondary')).padding(16)
      Button($r('app.string.retry')).onClick(() => this.model.retry())
    } else if (this.count === 0) {
      Text($r('app.string.empty')).fontColor($r('sys.color.ohos_id_color_text_secondary')).padding(16)
    }
  }
  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column({ space: 8 }) {
      if (this.count === 0) { Column() { this.status() }.padding({ top: this.topInset }) }
      Refresh({ refreshing: $$this.refreshing }) {
        WaterFlow({ scroller: this.scroller }) {
          LazyForEach(this.source, (item: Artwork) => {
            FlowItem() {
              ArtworkCard({ item: item, cardWidth: this.cardWidth, onOpen: (item: Artwork) => { ArtworkNavigation.stage(this.rows); this.onOpen(item); } })
            }.width(this.cardWidth)
          }, (item: Artwork) => item.id)
        }.columnsTemplate(this.columns).columnsGap(8).rowsGap(16).cachedCount(2, true).clip(false)
          .contentStartOffset(this.topInset).contentEndOffset(this.bottomInset)
          .width('100%').height('100%')
          .onScrollIndex((_first: number, last: number) => this.model.visible(last))
          .onReachEnd(() => this.model.visible(this.count - 1))
          .onAreaChange((_old: Area, area: Area) => {
            this.viewportWidth = Number(area.width); this.viewportHeight = Number(area.height); this.layoutGrid();
          })
      }.layoutWeight(1).clip(false).onRefreshing(() => { this.model.refresh(); if (!this.busy) this.refreshing = false; })
      if (this.count > 0 && this.error) { Column() { this.status() }.padding({ bottom: this.bottomInset }) }
      }.width('100%').height('100%').padding({ left: 16, right: 16 })
      if (this.count > 0 && this.busy && !this.refreshing) {
        LoadingProgress().width(24).height(24).accessibilityText($r('app.string.loading'))
          .margin({ bottom: this.bottomInset + 8 }).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
      }
    }.width('100%').height('100%')
  }
}
