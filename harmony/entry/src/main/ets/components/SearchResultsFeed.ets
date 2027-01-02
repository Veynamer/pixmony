import { ArtworkNavigation } from '../model/ArtworkNavigation';
import { Artwork, UserProfile, Novel, SearchHit, SearchRoute, SearchFilter, RequestArgs, CollectionRoute, WorkSeries } from '../model/Models';
import { ArtworkSource } from '../model/ArtworkSource';
import { FeedModel, FeedState } from '../model/FeedModel';
import { SettingsStore } from '../services/SettingsStore';
import { Client } from '../services/Client';
import { ArtworkCard } from './ArtworkCard';
import { ArtworkImage } from './ArtworkImage';
import { GlassIconButton } from './GlassIconButton';
import { NovelPreviewCard } from './NovelPreviewCard';

@Component
export struct SearchResultsFeed {
  route: SearchRoute = { word: '', kind: 'illust', byId: false };
  collection?: CollectionRoute;
  @Prop edgeToEdge: boolean = false;
  @Prop @Watch('reset') filter: SearchFilter;
  @Prop @Watch('activate') active: boolean = false;
  @Prop @Watch('syncVisibility') epoch: number = 0;
  onOpen: (item: Artwork) => void = () => {};
  onUser: (id: string, name: string) => void = () => {};
  onNovel: (novel: Novel) => void = () => {};
  onSeries: (series: WorkSeries) => void = () => {};
  onLatest: () => void = () => {};
  @State private busy: boolean = false;
  @State private failed: boolean = false;
  @State private refreshing: boolean = false;
  @State private count: number = 0;
  @State private cardWidth: number = 160;
  @State private columns: string = '1fr 1fr';
  @State private showTop: boolean = false;
  @State private pageNumber: number = 0;
  @State private hasNext: boolean = false;
  @State private manual: boolean = false;
  @State private singlePage: boolean = false;
  private scroller: Scroller = new Scroller();
  private source: ArtworkSource<SearchHit> = new ArtworkSource<SearchHit>();
  private rows: SearchHit[] = [];
  private planned: string = '';
  private model: FeedModel<SearchHit> = new FeedModel<SearchHit>(
    (operation: string, args: RequestArgs) => Client.shared.searchFeed(operation, args),
    (state: FeedState<SearchHit>) => {
      this.busy = state.busy; this.failed = state.failed; this.count = state.items.length;
      this.singlePage = state.singlePage ?? false; this.hasNext = !!state.next; this.pageNumber = this.model.pageNumber();
      if (this.rows !== state.items) { this.rows = state.items; this.source.replace(state.items); }
      if (!state.busy) this.refreshing = false;
    });
  aboutToAppear(): void { this.manual = !this.collection && SettingsStore.shared.bool('pagedSearch'); this.model.setManualPaging(this.manual); this.reset(); }
  aboutToDisappear(): void { this.model.dispose(); }
  private syncVisibility(): void {
    this.model.retain((hit: SearchHit) => hit.artwork ? Client.shared.visibleArtwork(hit.artwork) : hit.novel ? Client.shared.visibleNovel(hit.novel) : !Client.shared.blocked(hit.user?.id ?? ''));
  }
  private activate(): void { this.model.activate(this.active && Client.shared.signedIn()); }
  private reset(): void {
    if (this.collection) {
      const key = this.collection.operation + ':' + JSON.stringify(this.collection.args);
      if (this.planned !== key) {
        this.planned = key; this.model.activate(false); this.model.reset(this.collection.operation, this.collection.args);
      }
      this.activate(); return;
    }
    const args: RequestArgs = { word: this.route.word, kind: this.route.kind };
    if (this.route.kind !== 'user') {
      args.target = this.filter.target; args.sort = this.filter.sort; args.hideAi = this.filter.hideAi;
      args.startDate = this.filter.startDate; args.endDate = this.filter.endDate; args.bookmarkTag = this.filter.bookmarkTag;
      args.bookmarkMin = this.filter.bookmarkMin; args.bookmarkMax = this.filter.bookmarkMax;
    }
    const key = (this.route.byId ? 'id:' : 'query:') + JSON.stringify(args);
    if (this.planned === key) { this.activate(); return; }
    this.planned = key; this.model.activate(false);
    this.model.reset(this.route.byId ? 'searchId' : 'search', args);
    this.showTop = false;
    this.scroller.scrollEdge(Edge.Top);
    this.activate();
  }
  @Builder
  status() {
    Column({ space: 16 }) {
      if (!Client.shared.signedIn()) { Text($r('app.string.login_required')) }
      else if (this.busy) { LoadingProgress().width(40).height(40).accessibilityText($r('app.string.loading')) }
      else if (this.failed) {
        Text($r('app.string.request_failed'))
        Button($r('app.string.retry')).onClick(() => this.model.retry())
      } else { Text($r('app.string.empty')) }
    }.width('100%').padding(24)
  }
  @Builder
  userCard(user: UserProfile) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 12 }) {
        ArtworkImage({ src: user.avatar }).width(64).height(64).borderRadius(32).clip(true)
        Text(user.name).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
        Text('ID: ' + user.id).fontSize($r('sys.float.ohos_id_text_size_body2'))
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
      }.width('100%').padding(16)
    }.width(this.cardWidth).borderRadius(20).onClick(() => this.onUser(user.id, user.name))
  }
  @Builder
  novelCard(novel: Novel) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 8 }) {
        ArtworkImage({ src: novel.preview }).width(this.cardWidth).height(this.cardWidth)
        Text(novel.title).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).padding({ left: 12, right: 12 })
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
        Text(novel.author).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).padding({ left: 12, right: 12, bottom: 12 })
          .fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
      }.width(this.cardWidth)
    }.width(this.cardWidth).borderRadius(20).clip(true).onClick(() => this.onNovel(novel))
  }
  @Builder
  seriesCard(series: WorkSeries) {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 12 }) {
        ArtworkImage({ src: series.preview }).width(96).height(96).borderRadius(16).clip(true)
        Column({ space: 8 }) {
          Text(series.title).fontWeight(FontWeight.Medium).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text($r('app.string.works_count', series.count)).fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').padding(12)
    }.width(this.cardWidth).borderRadius(20).onClick(() => this.onSeries(series))
  }
  @Builder
  limitNotice() {
    if (this.manual && !this.singlePage && this.count > 0) {
      Row({ space: 12 }) {
        Button($r('app.string.previous_page')).enabled(this.pageNumber > 1 && !this.busy)
          .onClick(() => { this.model.previousPage(); this.scroller.scrollEdge(Edge.Top); })
        Text(this.pageNumber.toString()).layoutWeight(1).textAlign(TextAlign.Center)
        Button($r('app.string.next_page')).enabled(this.hasNext && !this.busy)
          .onClick(() => { this.model.nextPage(); this.scroller.scrollEdge(Edge.Top); })
      }.width('100%').padding(12)
    }
    if (this.singlePage && this.count > 0) {
      Column({ space: 8 }) {
        Text($r('app.string.popular_preview_paging_unavailable')).fontSize($r('sys.float.ohos_id_text_size_body2'))
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        Button($r('app.string.switch_to_latest')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(this.onLatest)
      }.width('100%').padding(12)
    }
  }
  build() {
    Stack({ alignContent: Alignment.Center }) {
      Refresh({ refreshing: $$this.refreshing }) {
        WaterFlow({ scroller: this.scroller, footer: () => { this.limitNotice(); } }) {
          LazyForEach(this.source, (hit: SearchHit) => {
            FlowItem() {
              if (hit.artwork) { ArtworkCard({ item: hit.artwork, cardWidth: this.cardWidth, compact: !SettingsStore.shared.bool('searchOriginalAspect'), epoch: this.epoch, onOpen: (item: Artwork) => { ArtworkNavigation.stage(this.rows.filter((hit: SearchHit) => !!hit.artwork).map((hit: SearchHit) => hit.artwork as Artwork)); this.onOpen(item); } }) }
              else if (hit.user) { this.userCard(hit.user) }
              else if (hit.novel) {
                if (this.collection) { NovelPreviewCard({ novel: hit.novel, epoch: this.epoch, onOpen: this.onNovel, onSeries: this.onSeries }) }
                else { this.novelCard(hit.novel) }
              } else if (hit.series) { this.seriesCard(hit.series) }
            }.width(this.cardWidth)
          }, (hit: SearchHit) => hit.id)
        }.columnsTemplate(this.columns).columnsGap(8).rowsGap(8).cachedCount(2, true).clip(false)
          .contentStartOffset(16).contentEndOffset(80).width('100%').height('100%')
          .onAreaChange((_old: Area, area: Area) => {
            const width = Number(area.width);
            const preferred = SettingsStore.shared.number(width > Number(area.height) ? 'spanCountLandscape' : 'spanCountPortrait', width > Number(area.height) ? -1 : 2);
            const count = preferred > 0 ? Math.max(2, Math.min(4, preferred)) : width >= 840 ? 4 : width >= 600 ? 3 : 2;
            const single = this.collection && ['userNovels', 'novelBookmarks', 'novelSeries', 'userSeries'].includes(this.collection.operation);
            this.columns = single ? '1fr' : '1fr '.repeat(count).trim();
            this.cardWidth = single ? width : Math.max(1, (width - (count - 1) * 8) / count);
          })
          .onScrollIndex((first: number, last: number) => { this.showTop = first > 1; this.model.visible(last); })
          .onReachEnd(() => this.model.visible(this.count - 1))
      }.width('100%').height('100%').clip(!this.edgeToEdge)
        .onRefreshing(() => { this.model.refresh(); if (!this.busy) this.refreshing = false; })
      if (this.count === 0) { this.status() }
      if (this.count > 0 && this.failed) {
        Button($r('app.string.retry')).onClick(() => this.model.retry()).margin({ bottom: 16 }).layoutGravity(LocalizedAlignment.BOTTOM)
      }
      if (this.count > 0 && this.busy && !this.refreshing) {
        LoadingProgress().width(24).height(24).margin({ bottom: 16 }).layoutGravity(LocalizedAlignment.BOTTOM)
      }
      if (this.showTop) {
        Row() {
          Blank()
          GlassIconButton({ glyph: $r('sys.symbol.arrow_up'), label: $r('app.string.back_to_top'), buttonSize: 48,
            onAction: () => { this.scroller.scrollEdge(Edge.Top, { velocity: 6000 }); } })
        }.width('100%').margin({ bottom: 16 }).layoutGravity(LocalizedAlignment.BOTTOM)
          .transition(TransitionEffect.OPACITY.animation({ duration: 220 }))
      }
    }.width('100%').height('100%').padding({ left: 16, right: 16 }).clip(false)
  }
}
