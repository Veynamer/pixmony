import { Artwork, TrendingTag } from '../model/Models';
import { LengthMetrics } from '@kit.ArkUI';
import { Client } from '../services/Client';
import { SearchStore } from '../services/SearchStore';
import { Feed } from './Feed';
import { TrendingCard } from './TrendingCard';
import { GlassIconButton } from './GlassIconButton';

@Component
export struct SearchPage {
  @Prop @Watch('reset') epoch: number = 0;
  @Prop @Watch('activate') active: boolean = false;
  @Prop @Watch('remember') query: string = '';
  @Prop editing: boolean = false;
  @Prop topInset: number = 16;
  onSearch: (word: string) => void = () => {};
  onOpen: (item: Artwork) => void = () => {};
  @State private trending: TrendingTag[] = [];
  @State private tags: string[] = [];
  @State private history: string[] = [];
  @State private busy: boolean = false;
  @State private failed: boolean = false;
  @State private storageFailed: boolean = false;
  @State private showTags: boolean = false;
  @State private tagDraft: string = '';
  @State private gridWidth: number = 328;
  private owner: string = '';
  private sequence: number = 0;
  private loaded: boolean = false;
  private recorded: string = '';
  private store?: SearchStore;
  private previewScroller: Scroller = new Scroller();
  private resultsScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    try { if (context) this.store = SearchStore.open(context); } catch (_) { this.storageFailed = true; }
    this.activate();
  }
  aboutToDisappear(): void { ++this.sequence; }
  private reset(): void {
    ++this.sequence; this.loaded = false; this.busy = false; this.failed = false;
    this.trending = []; this.tags = []; this.history = []; this.owner = ''; this.recorded = ''; this.showTags = false;
    this.activate();
  }
  private activate(): void {
    if (!this.active) { ++this.sequence; this.busy = false; return; }
    if (!this.loaded && !this.busy) this.load();
    else this.remember();
  }
  private async load(): Promise<void> {
    if (!this.active || this.busy || !Client.shared.signedIn()) return;
    const sequence = ++this.sequence;
    this.busy = true; this.failed = false;
    try {
      const owner = await Client.shared.searchOwner();
      if (sequence !== this.sequence) return;
      this.owner = owner; this.readSaved(); this.remember();
      const tags = await Client.shared.trending();
      if (sequence !== this.sequence) return;
      this.trending = tags; this.loaded = true;
    } catch (_) { if (sequence === this.sequence) this.failed = true; }
    finally { if (sequence === this.sequence) this.busy = false; }
  }
  private readSaved(): void {
    try {
      if (!this.store || !this.owner) return;
      const data = this.store.load(this.owner);
      this.tags = data.tags; this.history = data.history;
    } catch (_) { this.storageFailed = true; }
  }
  private remember(): void {
    if (!this.active || !this.owner || !this.store || !this.query.trim() || this.recorded === this.query) return;
    this.recorded = this.query;
    try { this.persist(this.store.remember(this.owner, this.query)); } catch (_) { this.storageFailed = true; }
  }
  private persist(write: Promise<void>): void {
    const sequence = this.sequence;
    this.storageFailed = false; this.readSaved();
    write.catch(() => { if (sequence === this.sequence) this.storageFailed = true; });
  }
  private toggleTag(word: string): void {
    if (!this.store || !this.owner) return;
    try { this.persist(this.store.toggleTag(this.owner, word)); } catch (_) { this.storageFailed = true; }
  }
  private clearHistory(): void {
    if (!this.store || !this.owner) return;
    this.recorded = '';
    try { this.persist(this.store.clearHistory(this.owner)); } catch (_) { this.storageFailed = true; }
  }
  private columns(): number { return Math.max(2, Math.min(6, Math.floor((this.gridWidth + 8) / 112))); }
  private tileSize(): number { return Math.max(1, (this.gridWidth - (this.columns() - 1) * 8) / this.columns()); }
  private gridHeight(): number {
    const rows = Math.ceil(this.trending.length / this.columns());
    return rows * this.tileSize() + Math.max(0, rows - 1) * 8;
  }
  @Builder
  sectionHeading(title: Resource) {
    Text(title).fontSize($r('sys.float.ohos_id_text_size_headline6')).fontWeight(FontWeight.Medium)
      .fontColor($r('sys.color.ohos_id_color_text_primary')).width('100%').margin({ bottom: 12 })
  }
  @Builder
  tagButtons(values: string[]) {
    Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
      ForEach(values, (tag: string) => {
        Button('#' + tag, { type: ButtonType.Capsule }).controlSize(ControlSize.SMALL)
          .labelStyle({ maxLines: 1, overflow: TextOverflow.Ellipsis }).constraintSize({ maxWidth: '100%', minHeight: 36 })
          .onClick(() => { this.showTags = false; this.onSearch(tag); })
      }, (tag: string) => tag)
    }.width('100%')
  }
  @Builder
  savedTags() {
    this.sectionHeading($r('app.string.bookmark_tags'))
    if (this.tags.length === 0) {
      Column({ space: 12 }) {
        Row({ space: 10 }) {
          SymbolGlyph($r('sys.symbol.bookmark')).fontSize(24).fontColor([$r('sys.color.ohos_id_color_text_secondary')])
          Text($r('app.string.no_saved_tags')).fontSize($r('sys.float.ohos_id_text_size_body1'))
            .fontColor($r('sys.color.ohos_id_color_text_secondary')).layoutWeight(1)
        }.justifyContent(FlexAlign.Center)
        Button($r('app.string.view_all')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => { this.showTags = true; })
      }.width('100%').padding({ top: 20, bottom: 28, left: 16, right: 16 })
    } else {
      this.tagButtons(this.tags.slice(0, 6))
      Button($r('app.string.view_all')).buttonStyle(ButtonStyleMode.TEXTUAL).margin({ top: 8 })
        .onClick(() => { this.showTags = true; })
    }
  }
  @Builder
  savedTagsSheet() {
    Column({ space: 16 }) {
      this.sectionHeading($r('app.string.bookmark_tags'))
      Row({ space: 8 }) {
        TextInput({ text: this.tagDraft, placeholder: $r('app.string.enter_keywords') })
          .maxLength(200).layoutWeight(1).onChange((value: string) => { this.tagDraft = value; })
        Button($r('app.string.save_tag')).enabled(this.tagDraft.trim().length > 0 && this.owner.length > 0)
          .onClick(() => {
            if (!this.tags.includes(this.tagDraft.trim())) this.toggleTag(this.tagDraft);
            this.tagDraft = '';
          })
      }.width('100%')
      if (this.storageFailed) { Text($r('app.string.search_save_failed')).fontColor($r('sys.color.ohos_id_color_text_secondary')) }
      List({ space: 8 }) {
        ForEach(this.tags, (tag: string) => {
          ListItem() {
            Row({ space: 8 }) {
              Button('#' + tag).buttonStyle(ButtonStyleMode.TEXTUAL).layoutWeight(1)
                .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
                .onClick(() => { this.showTags = false; this.onSearch(tag); })
              Button($r('app.string.remove_tag')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => this.toggleTag(tag))
            }.width('100%')
          }
        }, (tag: string) => tag)
      }.width('100%').layoutWeight(1)
    }.width('100%').height('100%').padding(24)
  }
  @Builder
  preview() {
    Refresh({ refreshing: $$this.busy }) {
      Scroll(this.previewScroller) {
        Column() {
          this.savedTags()
          if (this.history.length > 0) {
            Row() {
              Text($r('app.string.search_history')).fontSize($r('sys.float.ohos_id_text_size_headline6')).layoutWeight(1)
              Button($r('app.string.clear_history')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => this.clearHistory())
            }.width('100%').margin({ top: 16, bottom: 8 })
            this.tagButtons(this.history.slice(0, this.editing ? 30 : 6))
          }
          Column() {
            this.sectionHeading($r('app.string.popular_tags'))
            if (!Client.shared.signedIn()) { Text($r('app.string.login_required')).padding(16) }
            else if (this.failed) {
              Text($r('app.string.request_failed')).padding(12)
              Button($r('app.string.retry')).onClick(() => this.load())
            } else if (this.busy && this.trending.length === 0) { LoadingProgress().width(40).height(40) }
            else if (!this.busy && this.trending.length === 0) { Text($r('app.string.no_popular_tags')).padding(16) }
            if (this.trending.length > 0) {
              Grid() {
                ForEach(this.trending, (tag: TrendingTag) => {
                  GridItem() {
                    TrendingCard({ tag: tag, saved: this.tags.includes(tag.name), onSearch: this.onSearch,
                      onSave: (word: string) => this.toggleTag(word) })
                  }.height(this.tileSize())
                }, (tag: TrendingTag) => tag.name)
              }.columnsTemplate('1fr '.repeat(this.columns()).trim()).columnsGap(8).rowsGap(8)
                .width('100%').height(this.gridHeight()).enableScrollInteraction(false)
            }
          }.width('100%').margin({ top: 24 }).alignItems(HorizontalAlign.Start)
          if (this.storageFailed) { Text($r('app.string.search_save_failed')).padding(12) }
        }.width('100%').padding({ top: this.topInset, bottom: 112 }).alignItems(HorizontalAlign.Start)
          .onAreaChange((_old: Area, area: Area) => { this.gridWidth = Number(area.width); })
      }.width('100%').height('100%').scrollBar(BarState.Off)
    }.width('100%').height('100%').onRefreshing(() => { this.busy = false; this.load(); })
      .padding({ left: 16, right: 16 })
  }
  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      if (!this.query || this.editing) { this.preview() }
      else {
        Feed({ scroller: this.resultsScroller, operation: 'search', word: this.query, epoch: this.epoch,
          active: this.active, topInset: this.topInset, bottomInset: 112, onOpen: this.onOpen })
        GlassIconButton({ glyph: $r('sys.symbol.bookmark'), label: this.tags.includes(this.query) ?
          $r('app.string.remove_tag') : $r('app.string.save_tag'), marked: this.tags.includes(this.query),
          available: this.owner.length > 0, buttonSize: 56, onAction: () => this.toggleTag(this.query) })
          .margin({ right: 16, bottom: 104 })
      }
    }.width('100%').height('100%')
      .bindSheet($$this.showTags, this.savedTagsSheet(), { height: SheetSize.LARGE, showClose: true })
  }
}
