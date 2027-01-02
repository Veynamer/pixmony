import { HdsNavDestination, HdsNavigationTitleBarOptions, HdsTabs } from '@kit.UIDesignKit';
import { Artwork, Novel, SearchRoute, SearchFilter } from '../model/Models';
import { Client } from '../services/Client';
import { SettingsStore } from '../services/SettingsStore';
import { SearchStore } from '../services/SearchStore';
import { glassTabs, glassTitle } from './NativeStyle';
import { GlassIconButton } from './GlassIconButton';
import { SearchResultsFeed } from './SearchResultsFeed';
import { SearchFilterSheet } from './SearchFilterSheet';

@Component
export struct SearchResultsPage {
  route: SearchRoute = { word: '', kind: 'illust', byId: false };
  @Prop epoch: number = 0;
  onBack: () => void = () => {};
  onEdit: (route: SearchRoute) => void = () => {};
  onOpen: (item: Artwork) => void = () => {};
  onUser: (id: string, name: string) => void = () => {};
  onNovel: (novel: Novel) => void = () => {};
  @State private selected: number = 0;
  @State private active: boolean = false;
  @State private showSheet: boolean = false;
  @State private sheet: string = 'filter';
  @State private premium: boolean = false;
  @State private filter: SearchFilter = { target: 'partial_match_for_tags', sort: 'popular_desc', hideAi: true, startDate: '', endDate: '', bookmarkTag: '' };
  private swiper: SwiperController = new SwiperController();
  private generation: number = 0;
  private hasTabs(): boolean { return !this.route.byId && this.route.kind !== 'user'; }
  private hasActions(): boolean { return this.hasTabs() && this.selected === 0; }
  private switchTab(index: number): void {
    if (this.selected === index) return;
    this.selected = index; this.swiper.changeIndex(index, true);
  }
  private async show(): Promise<void> {
    const generation = ++this.generation;
    try {
      const owner = await Client.shared.searchOwner();
      if (generation !== this.generation) return;
      const context = this.getUIContext().getHostContext();
      if (context) {
        const stored = SearchStore.open(context).loadFilter(owner, this.route.kind, SettingsStore.shared.text('searchDefaultsRevision'));
        if (stored && this.route.kind !== 'user') this.filter = stored;
      }
      if (context) await SearchStore.open(context).remember(owner, this.route.word, this.route.kind, this.route.byId);
    } catch (_) {
      if (generation === this.generation) this.getUIContext().getPromptAction().showToast({ message: $r('app.string.search_save_failed') });
    }
    if (generation !== this.generation) return; this.active = true;
    try {
      const premium = await Client.shared.searchPremium();
      if (generation === this.generation) this.premium = premium;
    } catch (_) {}
  }
  aboutToAppear(): void {
    this.filter = { target: SettingsStore.shared.text('defaultSearchTarget', 'partial_match_for_tags'),
      sort: SettingsStore.shared.text('defaultSearchSort', 'popular_desc'), hideAi: !SettingsStore.shared.bool('searchShowAi'), startDate: '', endDate: '', bookmarkTag: '' };
  }
  private hide(): void { this.active = false; ++this.generation; this.showSheet = false; }
  private openSheet(section: string): void { this.sheet = section; this.showSheet = true; }
  private applyFilter(filter: SearchFilter): void {
    this.filter = filter;
    const context = this.getUIContext().getHostContext(); const owner = Client.shared.userId();
    if (context && owner && this.route.kind !== 'user') SearchStore.open(context).saveFilter(owner, this.route.kind, filter,
      SettingsStore.shared.text('searchDefaultsRevision')).catch(() => {
        this.getUIContext().getPromptAction().showToast({ message: $r('app.string.search_save_failed') });
      });
  }
  private latest(): void {
    const filter = JSON.parse(JSON.stringify(this.filter)) as SearchFilter;
    filter.sort = 'date_desc'; this.applyFilter(filter);
  }
  private header(): HdsNavigationTitleBarOptions {
    const options = glassTitle('');
    options.content = { title: { mainTitle: '' }, menu: { value: [] }, stackBuilder: () => { this.resultHeader(); } };
    if (this.hasTabs()) options.content.bottomBuilder = { builder: () => { this.resultTabs(); }, height: 48 };
    return options;
  }
  @Builder
  resultHeader() {
    Row({ space: 4 }) {
      GlassIconButton({ glyph: $r('sys.symbol.arrow_left'), label: $r('app.string.go_back'), glass: false,
        buttonSize: 40, onAction: this.onBack })
      Button({ type: ButtonType.Normal }) {
        Text(this.route.word).width('100%').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontSize($r('sys.float.ohos_id_text_size_headline6')).fontColor($r('sys.color.ohos_id_color_text_primary'))
      }.layoutWeight(1).backgroundColor(Color.Transparent).onClick(() => this.onEdit(this.route))
        .accessibilityText($r('app.string.enter_keywords'))
      if (this.hasActions()) {
        GlassIconButton({ glyph: $r('sys.symbol.calendar'), label: $r('app.string.date_range'), glass: false,
          marked: !!this.filter.startDate || !!this.filter.endDate, buttonSize: 40, onAction: () => this.openSheet('date') })
        GlassIconButton({ glyph: $r('sys.symbol.bookmark'), label: $r('app.string.bookmark_range'), glass: false,
          marked: !!this.filter.bookmarkTag || this.filter.bookmarkMin !== undefined, buttonSize: 40, onAction: () => this.openSheet('bookmarks') })
        GlassIconButton({ glyph: $r('sys.symbol.slider_horizontal_2'), label: $r('app.string.filter'), glass: false,
          buttonSize: 40, onAction: () => this.openSheet('filter') })
      }
    }.width('100%').height('100%').padding({ left: 12, right: 12 })
  }
  @Builder
  resultTabs() {
    HdsTabs({ barPosition: BarPosition.End, index: this.selected }) {
      TabContent() { Column() {}.height(0) }.tabBar(this.route.kind === 'novel' ? $r('app.string.novels') : $r('app.string.illustrations'))
      TabContent() { Column() {}.height(0) }.tabBar($r('app.string.users'))
    }.barMode(BarMode.Fixed).barHeight(40).barOverlap(true).vertical(false).scrollable(false)
      .barBackgroundStyle({ maskColor: Color.Transparent, maskHeight: 48 })
      .barFloatingStyle(glassTabs(4, { maskColor: Color.Transparent, maskHeight: 48 })).animationDuration(260)
      .onTabBarClick((index: number) => this.switchTab(index)).onChange((index: number) => this.switchTab(index))
      .width('100%').height(48).backgroundColor(Color.Transparent).clip(false)
  }
  @Builder
  filters() {
    SearchFilterSheet({ filter: this.filter, section: this.sheet, novel: this.route.kind === 'novel', premium: this.premium,
      onApply: (filter: SearchFilter) => { this.showSheet = false; this.applyFilter(filter); } })
  }
  build() {
    HdsNavDestination() {
      if (this.hasTabs()) {
        Swiper(this.swiper) {
          SearchResultsFeed({ route: this.route, filter: this.filter, active: this.active && this.selected === 0,
            epoch: this.epoch, onOpen: this.onOpen, onUser: this.onUser, onNovel: this.onNovel, onLatest: () => this.latest() })
          SearchResultsFeed({ route: { word: this.route.word, kind: 'user', byId: false }, filter: this.filter,
            active: this.active && this.selected === 1, epoch: this.epoch, onUser: this.onUser })
        }.index(0).loop(false).indicator(false).cachedCount(1).duration(260).curve(Curve.EaseInOut)
          .onAnimationStart((_index: number, target: number) => { this.selected = target; })
          .onChange((index: number) => { this.selected = index; }).width('100%').height('100%').clip(false)
      } else {
        SearchResultsFeed({ route: this.route, filter: this.filter, active: this.active, epoch: this.epoch,
          onOpen: this.onOpen, onUser: this.onUser, onNovel: this.onNovel, onLatest: () => this.latest() })
      }
    }.titleBar(this.header()).hideBackButton(true).onShown(() => this.show()).onHidden(() => this.hide())
      .bindSheet($$this.showSheet, this.filters(), { height: SheetSize.LARGE, showClose: true })
  }
}
