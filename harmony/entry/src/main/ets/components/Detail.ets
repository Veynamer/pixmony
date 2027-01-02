import { common } from '@kit.AbilityKit';
import { Artwork, WorkSeries } from '../model/Models';
import { ArtworkDetailModel, ArtworkDetailState, PreviewControls } from '../model/ArtworkDetailModel';
import { ArtworkSource } from '../model/ArtworkSource';
import { ArtworkNavigation } from '../model/ArtworkNavigation';
import { FeedModel, FeedState } from '../model/FeedModel';
import { Client } from '../services/Client';
import { ArtworkShare } from '../services/ArtworkShare';
import { DownloadQueue } from '../services/DownloadQueue';
import { SettingsStore } from '../services/SettingsStore';
import { ArtworkViewer } from './ArtworkViewer';
import { ArtworkPage } from './ArtworkPage';
import { ArtworkInfo } from './ArtworkInfo';
import { ArtworkAuthor } from './ArtworkAuthor';
import { ArtworkSeries } from './ArtworkSeries';
import { ArtworkCard } from './ArtworkCard';
import { UgoiraPlayer } from './UgoiraPlayer';
import { BookmarkEditor } from './BookmarkEditor';
import { GlassIconButton } from './GlassIconButton';
import { DownloadSheet } from './DownloadSheet';
import { SettingsRow } from './SettingsRow';

interface RelatedRow { id: string; items: Artwork[]; }

@Component
export struct Detail {
  @Prop item: Artwork;
  @Prop @Watch('activity') active: boolean = true;
  onInteraction: (locked: boolean) => void = () => {};
  onBookmarkChanged: () => void = () => {};
  onAuthor: (id: string, name: string) => void = () => {};
  onTag: (tag: string) => void = () => {};
  onOpen: (item: Artwork) => void = () => {};
  onSeries: (series: WorkSeries) => void = () => {};
  onComments: (id: string) => void = () => {};
  onLink: (url: string) => void = () => {};
  onBack: () => void = () => {};
  onHome: () => void = () => {};
  @State private artwork: Artwork | undefined = undefined;
  @State private works: Artwork[] = [];
  @State private loading: boolean = false;
  @State private failed: boolean = false;
  @State private worksFailed: boolean = false;
  @State private busy: boolean = false;
  @State private saving: boolean = false;
  @State private selected: number = 0;
  @State private fullscreen: boolean = false;
  @State private controlsVisible: boolean = true;
  @State private sheetVisible: boolean = false;
  @State private sheetKind: string = '';
  @State private imageIndex: number = 0;
  @State private imageSize: number = 0;
  private imageUrl: string = '';
  @State private blocked: boolean = false;
  @State private privateBookmark: boolean = false;
  @State private relatedBusy: boolean = false;
  @State private relatedFailed: boolean = false;
  @State private relatedCount: number = 0;
  @State private viewportWidth: number = 360;
  @State private wide: boolean = false;
  @State private epoch: number = 0;
  @State private visible: boolean = false;
  private initialized: boolean = false;
  private loaded: boolean = false;
  private lifetime: number = 0;
  private sizeSequence: number = 0;
  private scroller: ListScroller = new ListScroller();
  private information: ListScroller = new ListScroller();
  private relatedSource: ArtworkSource<RelatedRow> = new ArtworkSource<RelatedRow>();
  private relatedItems: Artwork[] = [];
  private controls: PreviewControls = new PreviewControls(() => SettingsStore.shared.bool('autoHidePreviewControls', true),
    (visible: boolean) => { this.controlsVisible = visible; });
  private model: ArtworkDetailModel = new ArtworkDetailModel((id: string) => Client.shared.artwork(id),
    (userId: string) => Client.shared.feed('user', { userId: userId, kind: 'illust' }), (state: ArtworkDetailState) => {
      this.artwork = state.artwork; this.works = state.works; this.loading = state.busy;
      this.failed = state.failed; this.worksFailed = state.worksFailed;
      if (!state.busy && state.artwork) { this.syncBookmark(); this.syncBlocked(); }
    });
  private related: FeedModel = new FeedModel((operation, args) => Client.shared.feed(operation, args), (state: FeedState) => {
    this.relatedBusy = state.busy; this.relatedFailed = state.failed; this.relatedCount = state.items.length;
    if (this.relatedItems !== state.items) { this.relatedItems = state.items; this.layoutRelated(); }
  });
  aboutToAppear(): void {
    ++this.lifetime; this.initialized = true; this.artwork = this.item;
    this.related.reset('related', { id: this.item.id }); this.activity();
  }
  aboutToDisappear(): void { ++this.lifetime; ++this.sizeSequence; this.model.dispose(); this.related.dispose(); this.controls.activate(false); }
  private activity(): void {
    if (!this.initialized) return;
    this.visible = this.active;
    if (this.active) {
      if (!this.loaded) { this.loaded = true; this.model.load(this.item); }
      ++this.epoch; this.syncBookmark(); this.syncBlocked(); this.controls.activate(true);
      if (this.artwork && !this.blocked) Client.shared.recordHistory(this.artwork).catch(() => {});
    } else { this.sheetVisible = false; this.fullscreen = false; this.controls.activate(false); this.related.activate(false); }
  }
  private open(item: Artwork, works: boolean = false): void {
    ArtworkNavigation.stage(works ? this.works : this.relatedItems); this.onOpen(item);
  }
  private syncBookmark(): void {
    if (!this.artwork) return;
    this.privateBookmark = Client.shared.privateBookmark(this.artwork.id);
    const value = Client.shared.bookmarked(this.artwork);
    if (value !== this.artwork.bookmarked) this.bookmarkState(value);
  }
  private syncBlocked(): void {
    this.blocked = Client.shared.blocked(this.item.userId) || Client.shared.blockedEntries('artworks').includes(this.item.id);
    this.related.activate(this.visible && !this.blocked);
  }
  private layoutRelated(): void {
    const columns = this.panelWidth() >= 600 ? 3 : 2;
    const rows: RelatedRow[] = [];
    for (let index = 0; index < this.relatedItems.length; index += columns) {
      rows.push({ id: this.relatedItems[index].id, items: this.relatedItems.slice(index, index + columns) });
    }
    this.relatedSource.replace(rows);
  }
  private panelWidth(): number { return this.wide ? this.viewportWidth * 0.45 : this.viewportWidth; }
  private pageCount(): number { return this.artwork?.type === 'ugoira' ? 1 : this.artwork?.pages.length ?? 1; }
  private async toggleBlock(): Promise<void> {
    const generation = this.lifetime;
    try {
      if (Client.shared.blocked(this.item.userId)) await Client.shared.block(this.item.userId, false);
      else await Client.shared.setBlocked('artworks', this.item.id, !this.blocked);
      if (generation === this.lifetime) { this.sheetVisible = false; this.syncBlocked(); this.onBookmarkChanged(); }
    } catch (_) { if (generation === this.lifetime) this.error(); }
  }
  private bookmarkState(value: boolean): void {
    if (!this.artwork) return;
    const copy = JSON.parse(JSON.stringify(this.artwork)) as Artwork;
    copy.bookmarks = Math.max(0, copy.bookmarks + (copy.bookmarked === value ? 0 : value ? 1 : -1));
    copy.bookmarked = value; this.artwork = copy;
  }
  private async bookmark(): Promise<void> {
    if (this.busy || this.loading || !this.artwork || this.blocked) return;
    const generation = this.lifetime; const old = this.artwork; this.busy = true;
    try {
      await Client.shared.bookmark(old);
      if (generation !== this.lifetime) return;
      this.bookmarkState(!old.bookmarked); this.privateBookmark = !old.bookmarked && SettingsStore.shared.bool('defaultPrivateBookmark'); this.onBookmarkChanged();
    } catch (_) { if (generation === this.lifetime) this.error(); }
    finally { if (generation === this.lifetime) this.busy = false; }
  }
  private requestDownload(): void {
    if (this.saving || this.loading || !this.artwork || this.blocked) return;
    if (this.artwork.type !== 'ugoira' && this.artwork.pageCount > 1) this.openSheet('download'); else this.save([0]);
  }
  private async save(indices: number[]): Promise<void> {
    if (this.saving || this.blocked) return;
    const generation = this.lifetime; this.saving = true; this.sheetVisible = false;
    try {
      const artwork = await Client.shared.artwork(this.item.id);
      if (generation !== this.lifetime || !this.visible) return;
      const animation = artwork.type === 'ugoira' ? await Client.shared.ugoira(artwork.id) : undefined;
      if (generation !== this.lifetime || !this.visible) return;
      const count = await DownloadQueue.shared.enqueue(artwork, indices, animation);
      if (generation === this.lifetime && this.visible) this.getUIContext().getPromptAction().showToast({
        message: count > 0 ? $r('app.string.download_add_to_queue') : $r('app.string.download_no_new_tasks') });
    } catch (_) { if (generation === this.lifetime && this.visible) this.error(); }
    finally { if (generation === this.lifetime) this.saving = false; }
  }
  private error(): void { this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
  private async share(image: boolean = false, saveAs: boolean = false): Promise<void> {
    if (!this.artwork || this.saving) return;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const generation = this.lifetime; this.saving = true; this.sheetVisible = false;
    try {
      if (image) await ArtworkShare.image(context, this.artwork, this.imageIndex, saveAs);
      else await ArtworkShare.text(context, this.artwork);
    } catch (_) { if (generation === this.lifetime && this.visible) this.error(); }
    finally { if (generation === this.lifetime) this.saving = false; }
  }
  private async copyLink(original: boolean = false): Promise<void> {
    if (!this.artwork) return;
    try { await ArtworkShare.copy(original ? this.imageUrl : ArtworkShare.link(this.artwork)); }
    catch (_) { this.error(); }
  }
  private async openSheet(kind: string, index: number = this.selected): Promise<void> {
    if (this.blocked || !this.artwork || (kind === 'bookmark' && (this.loading || this.busy))) return;
    this.sheetKind = kind; this.imageIndex = index; this.imageSize = 0; this.imageUrl = this.artwork.originalPages[index] ?? ''; this.sheetVisible = true; this.controls.setOverlay(true); this.onInteraction(true);
    const sequence = ++this.sizeSequence;
    if (kind === 'image') {
      try {
        const url = this.artwork.type === 'ugoira' ? (await Client.shared.ugoira(this.artwork.id)).url : (this.artwork.originalPages[index] ?? '');
        if (sequence !== this.sizeSequence || !this.sheetVisible) return; this.imageUrl = url;
        const size = await ArtworkShare.size(url);
        if (sequence === this.sizeSequence && this.sheetVisible) this.imageSize = size;
      } catch (_) {}
    }
  }
  private openImage(index: number): void {
    const allowed = this.controls.imageTap();
    if (!allowed || this.blocked || !SettingsStore.shared.bool('tapImageToOpenFullResolutionPreview', true)) return;
    this.selected = index; this.fullscreen = true; this.controls.setOverlay(true); this.onInteraction(true);
  }
  @Builder
  viewer() {
    ArtworkViewer({ pages: this.artwork?.pages ?? [], originalPages: this.artwork?.originalPages ?? [], mediumPages: this.artwork?.mediumPages ?? [], initialPage: this.selected,
      onPageChanged: (index: number) => { this.selected = index; }, onClose: () => { this.fullscreen = false; } })
  }
  @Builder
  sheet() {
    if (this.artwork) {
      if (this.sheetKind === 'download') { DownloadSheet({ artwork: this.artwork, onDownload: (pages: number[]) => { this.save(pages); } }) }
      else if (this.sheetKind === 'bookmark') {
        BookmarkEditor({ artwork: this.artwork, onSaved: (restrict: string) => {
          this.privateBookmark = restrict === 'private'; this.bookmarkState(true); this.sheetVisible = false; this.onBookmarkChanged();
        } })
      } else if (this.sheetKind === 'more') {
        Column({ space: 16 }) {
          ArtworkAuthor({ artwork: this.artwork, compact: true, epoch: this.epoch,
            onAuthor: (id: string, name: string) => { this.sheetVisible = false; this.onAuthor(id, name); } })
          SettingsRow({ title: $r('app.string.hide_illust'), onActivate: () => { this.toggleBlock(); } })
          SettingsRow({ title: $r('app.string.copy_link'), onActivate: () => { this.copyLink(); this.sheetVisible = false; } })
        }.padding(16).width('100%')
      } else {
        Column({ space: 8 }) {
          Text((this.imageIndex + 1).toString() + ' / ' + this.pageCount().toString()).fontWeight(FontWeight.Medium).width('100%')
          if (this.imageSize > 0) { Text((this.imageSize / 1024 / 1024).toFixed(2) + ' MB').fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%') }
          SettingsRow({ title: $r('app.string.download_current'), onActivate: () => { this.save([this.imageIndex]); } })
          if (this.artwork.type !== 'ugoira') {
            SettingsRow({ title: $r('app.string.share'), onActivate: () => { this.share(true); } })
            SettingsRow({ title: $r('app.string.save_as'), onActivate: () => { this.share(true, true); } })
          }
          SettingsRow({ title: $r('app.string.copy_link'), onActivate: () => { this.copyLink(true); this.sheetVisible = false; } })
        }.width('100%').padding(16)
      }
    }
  }
  @Builder
  topControls() {
    Stack() {
      Row({ space: 8 }) {
        GlassIconButton({ glyph: $r('sys.symbol.arrow_left'), label: $r('app.string.go_back'), onAction: this.onBack })
        GlassIconButton({ glyph: $r('sys.symbol.house'), label: $r('app.string.go_home'), onAction: this.onHome })
        Blank()
        if (!this.blocked) { GlassIconButton({ glyph: $r('sys.symbol.more'), label: $r('app.string.more_actions'), onAction: () => { this.openSheet('more'); } }) }
      }.width('100%')
      if (!this.blocked) {
        Text((this.selected + 1).toString() + ' / ' + this.pageCount().toString()).fontWeight(FontWeight.Medium)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 }).borderRadius(24).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
          .accessibilityDescription($r('app.string.pages'))
      }
    }.width('100%').padding(12).layoutGravity(LocalizedAlignment.TOP)
      .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
  }
  @Builder
  actionBar() {
    Row({ space: 4 }) {
      GlassIconButton({ glyph: $r('sys.symbol.arrow_down_to_line'), label: $r('app.string.artwork_download_pages'), glass: false,
        working: this.saving, available: !this.loading && (this.artwork?.type === 'ugoira' || !!this.artwork?.originalPages.some((url: string) => !!url)), onAction: () => this.requestDownload() })
      GlassIconButton({ glyph: $r('sys.symbol.share'), label: $r('app.string.share'), glass: false, available: !!this.artwork && !this.saving,
        onAction: () => { this.share(); } })
      GlassIconButton({ glyph: this.artwork?.bookmarked ? $r('sys.symbol.heart_fill') : $r('sys.symbol.heart'),
        label: this.artwork?.bookmarked ? $r('app.string.bookmark_remove') : $r('app.string.bookmark_add'), glass: false,
        marked: this.artwork?.bookmarked ?? false, working: this.busy, available: !this.loading, onAction: () => this.bookmark() })
        .gesture(LongPressGesture().onAction(() => { this.openSheet('bookmark'); }))
      if (this.privateBookmark && this.artwork?.bookmarked) { SymbolGlyph($r('sys.symbol.lock_fill')).fontSize(12).margin({ right: 6 }) }
    }.padding(4).borderRadius(28).backgroundColor(Color.Transparent).backgroundBlurStyle(BlurStyle.COMPONENT_THICK).clip(true)
      .margin({ bottom: 16 }).layoutGravity(LocalizedAlignment.BOTTOM)
  }
  @Builder
  imageItems() {
    if (!this.visible) {
      ListItem() { Column() {}.width('100%').aspectRatio(1) }
    } else if (this.artwork?.type === 'ugoira') {
      ListItem() { UgoiraPlayer({ artwork: this.artwork, active: this.visible && !this.fullscreen && !this.sheetVisible, onActions: () => { this.openSheet('image', 0); } }) }
    } else if (this.artwork) {
      ForEach(this.artwork.pages, (_src: string, index: number) => {
        ListItem() { ArtworkPage({ artwork: this.artwork as Artwork, index: index,
          onOpen: () => this.openImage(index), onActions: () => { this.openSheet('image', index); } }) }
      }, (_src: string, index: number) => this.item.id + ':' + index.toString())
    }
  }
  @Builder
  detailItems() {
    if (this.artwork) {
      ListItem() { ArtworkInfo({ artwork: this.artwork, onTag: this.onTag, onLink: this.onLink }) }
      if (this.artwork.series?.id) {
        ListItem() { ArtworkSeries({ artwork: this.artwork, onSeries: this.onSeries, onOpen: (item: Artwork) => this.open(item) }).padding({ left: 16, right: 16, top: 12 }) }
      }
      ListItem() {
        ArtworkAuthor({ artwork: this.artwork, works: this.works, contentWidth: this.panelWidth() - 32, epoch: this.epoch,
          onAuthor: this.onAuthor, onOpen: (item: Artwork) => this.open(item, true) }).padding({ left: 16, right: 16, top: 12 })
      }
      if (this.worksFailed) { ListItem() { Button($r('app.string.retry')).onClick(() => this.model.load(this.artwork as Artwork)).margin(16) } }
      ListItem() {
        Row() {
          Text($r('app.string.view_comments')).layoutWeight(1)
          if (this.artwork.comments !== undefined && this.artwork.comments !== null) { Text(this.artwork.comments.toString()).fontColor($r('sys.color.ohos_id_color_text_secondary')) }
          SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16).fontColor([$r('sys.color.ohos_id_color_text_tertiary')])
        }.padding(16).borderRadius(16).backgroundColor($r('sys.color.ohos_id_color_component_normal'))
          .onClick(() => this.onComments(this.item.id)).focusable(true).accessibilityGroup(true)
          .margin({ left: 16, right: 16, top: 12 })
      }
      if (this.loading) { ListItem() { LoadingProgress().width(32).height(32).margin(16) } }
      if (this.failed) { ListItem() { Button($r('app.string.retry')).onClick(() => this.model.load(this.item)).margin(16) } }
      ListItem() { Text($r('app.string.related_artworks')).fontWeight(FontWeight.Medium).padding({ left: 20, right: 16, top: 20, bottom: 12 }).width('100%') }
      LazyForEach(this.relatedSource, (row: RelatedRow) => {
        ListItem() {
          Row({ space: 8 }) {
            ForEach(row.items, (item: Artwork) => {
              ArtworkCard({ item: item, epoch: this.epoch, cardWidth: Math.max(1, (this.panelWidth() - 32 - (this.panelWidth() >= 600 ? 16 : 8)) / (this.panelWidth() >= 600 ? 3 : 2)),
                onOpen: (item: Artwork) => this.open(item) })
            }, (item: Artwork) => item.id)
          }.width('100%').padding({ left: 16, right: 16, bottom: 8 }).alignItems(VerticalAlign.Top)
        }.onVisibleAreaChange([0, 0.1], (visible: boolean) => {
          if (visible) this.related.visible(this.relatedItems.findIndex((item: Artwork) => item.id === row.id) + row.items.length - 1);
        })
      }, (row: RelatedRow) => row.id)
      if (this.relatedBusy) { ListItem() { LoadingProgress().width(32).height(32).margin(16) } }
      if (this.relatedFailed) { ListItem() { Button($r('app.string.retry')).onClick(() => this.related.retry()).margin(16) } }
    }
  }
  build() {
    Column() {
      Stack({ alignContent: Alignment.Bottom }) {
        if (this.blocked) {
          Column({ space: 16 }) {
            Text(Client.shared.blocked(this.item.userId) ? $r('app.string.user_blocked') : $r('app.string.illust_hidden'))
            Button(Client.shared.blocked(this.item.userId) ? $r('app.string.cancel_user_blocked') : $r('app.string.show_illust')).onClick(() => this.toggleBlock())
          }.width('100%').height('100%').justifyContent(FlexAlign.Center)
        } else {
          Row() {
            List({ scroller: this.scroller }) {
              this.imageItems()
              if (!this.wide) { this.detailItems() }
            }.width(this.wide ? '55%' : '100%').height('100%').cachedCount(1).clip(false).contentEndOffset(112)
              .onScrollIndex((first: number, _last: number, center: number) => {
                this.controls.imageArea(this.wide || first < this.pageCount());
                if (first < this.pageCount()) {
                  const selected = Math.max(0, Math.min(center, this.pageCount() - 1));
                  if (this.selected !== selected && this.controls.visible()) this.controls.reveal(); this.selected = selected;
                }
              }).onReachEnd(() => { if (!this.wide) this.related.visible(this.relatedCount - 1); })
            if (this.wide) {
              List({ scroller: this.information }) { this.detailItems() }.width('45%').height('100%').cachedCount(2)
                .contentStartOffset(72).contentEndOffset(112).onReachEnd(() => this.related.visible(this.relatedCount - 1))
            }
          }.width('100%').height('100%')
        }
        if (this.controlsVisible || this.blocked) { this.topControls() }
        if (!this.blocked) { this.actionBar() }
      }.width('100%').height('100%').backgroundColor($r('sys.color.ohos_id_color_background'))
        .onAreaChange((_old: Area, area: Area) => {
          const width = Number(area.width); if (width === this.viewportWidth) return;
          this.viewportWidth = width; this.wide = width >= 840; this.layoutRelated();
        })
        .bindContentCover($$this.fullscreen, this.viewer, { onDisappear: () => {
          this.fullscreen = false; this.controls.setOverlay(this.sheetVisible); this.onInteraction(this.sheetVisible); this.scroller.scrollToIndex(this.selected, false);
        } })
        .bindSheet($$this.sheetVisible, this.sheet, { height: this.sheetKind === 'download' || this.sheetKind === 'bookmark' ? SheetSize.LARGE : SheetSize.FIT_CONTENT,
          showClose: true, onDisappear: () => { this.sheetVisible = false; ++this.sizeSequence; this.controls.setOverlay(this.fullscreen); this.onInteraction(this.fullscreen); } })
    }.width('100%').height('100%')
  }
}
