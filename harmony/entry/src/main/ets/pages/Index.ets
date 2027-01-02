import { HdsTabs, HdsNavigation, HdsNavDestination, HdsNavigationTitleMode, HdsNavigationTitleBarOptions } from '@kit.UIDesignKit';
import { SymbolGlyphModifier } from '@kit.ArkUI';
import { WebLogin } from '../components/WebLogin';
import { Artwork } from '../model/Models';
import { Feed } from '../components/Feed';
import { Account } from '../components/Account';
import { Detail } from '../components/Detail';
import { UserPage, UserRoute } from '../components/UserPage';
import { About } from '../components/About';
import { glassTabs, glassTitle } from '../components/NativeStyle';
import { GlassIconButton } from '../components/GlassIconButton';
import { SearchPage } from '../components/SearchPage';

const TAB_TRANSITION_MS: number = 260;

@Entry
@Component
struct Index {
  @State private paths: NavPathStack = new NavPathStack();
  private illustrations: Scroller = new Scroller();
  private manga: Scroller = new Scroller();
  private ranking: Scroller = new Scroller();
  private following: Scroller = new Scroller();
  private searchInput: SearchController = new SearchController();
  private account: ListScroller = new ListScroller();
  private sectionSwiper: SwiperController = new SwiperController();
  @State private selected: number = 0;
  @State private section: number = 0;
  @State private epoch: number = 0;
  @State private input: string = '';
  @State private query: string = '';
  @State private searchEditing: boolean = false;
  @State private titleBottom: number = 0;
  @State private sectionsBottom: number = 0;
  @State private contentTop: number = 0;
  private open(item: Artwork): void { this.paths.pushPath({ name: 'artwork', param: item }); }
  private submitSearch(word: string): void {
    const query = word.trim();
    if (!query) return;
    this.input = query; this.query = query;
    this.searchInput.stopEditing(); this.searchEditing = false;
  }
  private leaveSearch(): void {
    this.searchInput.stopEditing(); this.searchEditing = false; this.input = ''; this.query = '';
  }
  private switchSection(index: number): void {
    if (index === this.section) { return; }
    this.section = index;
    this.sectionSwiper.changeIndex(index, true);
  }
  private header(): HdsNavigationTitleBarOptions {
    const options = glassTitle($r('app.string.app_name'));
    options.enableComponentSafeArea = false;
    if (this.selected === 3) {
      options.content = { stackBuilder: () => { this.searchHeader(); } };
      return options;
    }
    options.content = {
      title: { mainTitle: $r('app.string.app_name') },
      stackBuilder: () => { this.measureTitle(); },
      menu: { value: [{ content: { icon: new SymbolGlyphModifier($r('sys.symbol.magnifyingglass'))
        .fontColor([$r('sys.color.ohos_id_color_text_primary')]),
        label: $r('app.string.search_tab'), action: () => { this.selected = 3; } } }] }
    };
    if (this.selected === 0) {
      options.content.bottomBuilder = { builder: () => { this.sectionTabs(); }, height: 48 };
    }
    return options;
  }
  private headerGap(): number {
    const bottom = this.selected === 0 ? Math.max(this.titleBottom, this.sectionsBottom) : this.titleBottom;
    return Math.max(0, bottom - this.contentTop);
  }
  @Builder
  measureTitle() {
    Column() {}.width('100%').height('100%').hitTestBehavior(HitTestMode.None)
      .onAreaChange((_old: Area, area: Area) => { this.titleBottom = Number(area.globalPosition.y) + Number(area.height); })
  }
  @Builder
  searchHeader() {
    Row({ space: 8 }) {
      if (this.query || this.searchEditing) {
        GlassIconButton({ glyph: $r('sys.symbol.arrow_left'), label: $r('app.string.go_back'),
          buttonSize: 40, glass: false, onAction: () => this.leaveSearch() })
      }
      Search({ value: this.input, placeholder: $r('app.string.enter_keywords'), controller: this.searchInput })
        .height(48).layoutWeight(1).maxLength(200).searchButton($r('app.string.search_tab'))
        .backgroundColor(Color.Transparent).backgroundBlurStyle(BlurStyle.COMPONENT_THICK).borderRadius(24)
        .onChange((value: string) => { this.input = value; if (!value.trim()) this.query = ''; })
        .onEditChange((editing: boolean) => { this.searchEditing = editing; })
        .onSubmit((value: string) => this.submitSearch(value))
    }.width('100%').height('100%').padding({ left: 16, right: 16 })
      .onAreaChange((_old: Area, area: Area) => { this.titleBottom = Number(area.globalPosition.y) + Number(area.height); })
  }
  @Builder
  sectionTabs() {
    Row() {
      HdsTabs({ barPosition: BarPosition.End, index: this.section }) {
        TabContent() { Column() {}.height(0) }
          .tabBar($r('app.string.illustrations'))
        TabContent() { Column() {}.height(0) }
          .tabBar($r('app.string.manga'))
      }.barMode(BarMode.Fixed).barHeight(40).barOverlap(true).vertical(false).scrollable(false)
        .barBackgroundStyle({ maskColor: Color.Transparent, maskHeight: 48 })
        .barFloatingStyle(glassTabs(4, { maskColor: Color.Transparent, maskHeight: 48 }))
        .animationDuration(TAB_TRANSITION_MS)
        .onTabBarClick((index: number) => { this.switchSection(index); })
        .onChange((index: number) => { this.switchSection(index); })
        .width('100%').height(48).backgroundColor(Color.Transparent).clip(false)
    }.width('100%').height(48).justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
      .onAreaChange((_old: Area, area: Area) => { this.sectionsBottom = Number(area.globalPosition.y) + Number(area.height); })
  }
  @Builder
  destination(name: string, param?: Object) {
    if (name === 'login') {
      WebLogin({ onComplete: () => { this.paths.pop(); ++this.epoch; } })
    } else if (name === 'artwork') {
      Detail({ item: param as Artwork, onBookmarkChanged: () => { ++this.epoch; },
        onBack: () => this.paths.pop(), onHome: () => { this.paths.clear(); this.selected = 0; },
        onAuthor: (id: string, author: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: author } as UserRoute }),
        onTag: (tag: string) => { this.paths.clear(); this.input = tag; this.query = tag; this.searchEditing = false; this.selected = 3; },
        onRelated: (id: string) => this.paths.pushPath({ name: 'related', param: id }) })
    } else if (name === 'user') {
      UserPage({ route: param as UserRoute, epoch: this.epoch, onOpen: (item: Artwork) => this.open(item) })
    } else if (name === 'bookmarks') {
      HdsNavDestination() {
        Feed({ operation: 'bookmarks', epoch: this.epoch, bottomInset: 16, onOpen: (item: Artwork) => this.open(item) })
      }.titleBar(glassTitle($r('app.string.bookmarks')))
    } else if (name === 'related') {
      HdsNavDestination() {
        Feed({ operation: 'related', artworkId: param as string, epoch: this.epoch, bottomInset: 16,
          onOpen: (item: Artwork) => this.open(item) })
      }.titleBar(glassTitle($r('app.string.related_works')))
    } else if (name === 'about') { About() }
  }
  build() {
    HdsNavigation(this.paths) {
      Stack({ alignContent: Alignment.BottomEnd }) {
        HdsTabs({ barPosition: BarPosition.End, index: this.selected }) {
          TabContent() {
            Swiper(this.sectionSwiper) {
              Feed({ operation: 'recommended', scroller: this.illustrations, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 0 && this.section === 0,
                onOpen: (item: Artwork) => this.open(item) })
              Feed({ operation: 'manga', scroller: this.manga, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 0 && this.section === 1,
                onOpen: (item: Artwork) => this.open(item) })
            }.index(0).loop(false).indicator(false).cachedCount(1)
              .duration(TAB_TRANSITION_MS).curve(Curve.EaseInOut)
              .onAnimationStart((_index: number, targetIndex: number) => { this.section = targetIndex; })
              .onChange((index: number) => { this.section = index; })
              .width('100%').height('100%').clip(false)
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.house')) }, $r('app.string.home_tab')))
          TabContent() {
            Feed({ operation: 'ranking', scroller: this.ranking, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 1,
              onOpen: (item: Artwork) => this.open(item) })
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.ranking')) }, $r('app.string.ranking')))
          TabContent() {
            Feed({ operation: 'following', scroller: this.following, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 2,
              onOpen: (item: Artwork) => this.open(item) })
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.heart')) }, $r('app.string.new_tab')))
          TabContent() {
            SearchPage({ query: this.query, editing: this.searchEditing, epoch: this.epoch, active: this.selected === 3,
              topInset: this.headerGap() + 16, onSearch: (word: string) => this.submitSearch(word),
              onOpen: (item: Artwork) => this.open(item) })
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.magnifyingglass')) }, $r('app.string.search_tab')))
          TabContent() {
            Account({ scroller: this.account, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 4,
              onProfile: (id: string, name: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: name } as UserRoute }),
              onBookmarks: () => this.paths.pushPath({ name: 'bookmarks' }), onFollowing: () => { this.selected = 2; },
              onAbout: () => this.paths.pushPath({ name: 'about' }), onWebLogin: () => this.paths.pushPath({ name: 'login' }),
              onChanged: () => {
                this.paths.clear(); this.input = ''; this.query = ''; this.searchEditing = false; ++this.epoch;
              } })
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.person')) }, $r('app.string.account')))
        }.barOverlap(true).vertical(false).animationDuration(TAB_TRANSITION_MS)
          .barFloatingStyle(glassTabs(8))
          .onChange((index: number) => { this.selected = index; }).width('100%').height('100%').clip(false)
        if (this.selected === 0) {
          GlassIconButton({ glyph: $r('sys.symbol.bookmark'), label: $r('app.string.bookmarks'), buttonSize: 56,
            onAction: () => this.paths.pushPath({ name: 'bookmarks' }) }).margin({ right: 16, bottom: 104 })
        }
      }.width('100%').height('100%')
        .onAreaChange((_old: Area, area: Area) => { this.contentTop = Number(area.globalPosition.y); })
    }.titleBar(this.header()).titleMode(HdsNavigationTitleMode.MINI).hideBackButton(true)
      .mode(NavigationMode.Auto).navDestination(this.destination)
      .width('100%').height('100%').backgroundColor($r('sys.color.ohos_id_color_background'))
  }
}
