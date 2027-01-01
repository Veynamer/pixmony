import { HdsTabs, HdsNavigation, HdsNavDestination, HdsNavigationTitleMode, HdsNavigationTitleBarOptions, hdsMaterial } from '@kit.UIDesignKit';
import { SymbolGlyphModifier } from '@kit.ArkUI';
import { WebLogin } from '../components/WebLogin';
import { Artwork } from '../model/Models';
import { Feed } from '../components/Feed';
import { Account } from '../components/Account';
import { Detail } from '../components/Detail';
import { UserPage, UserRoute } from '../components/UserPage';
import { About } from '../components/About';
import { glassTitle } from '../components/NativeStyle';
import { GlassIconButton } from '../components/GlassIconButton';

@Entry
@Component
struct Index {
  @State private paths: NavPathStack = new NavPathStack();
  private illustrations: Scroller = new Scroller();
  private manga: Scroller = new Scroller();
  private ranking: Scroller = new Scroller();
  private following: Scroller = new Scroller();
  private search: Scroller = new Scroller();
  private account: ListScroller = new ListScroller();
  @State private selected: number = 0;
  @State private section: number = 0;
  @State private epoch: number = 0;
  @State private input: string = '';
  @State private query: string = '';
  @State private titleBottom: number = 0;
  @State private sectionsBottom: number = 0;
  @State private contentTop: number = 0;
  @State private pageWidth: number = 360;
  private open(item: Artwork): void { this.paths.pushPath({ name: 'artwork', param: item }); }
  private header(): HdsNavigationTitleBarOptions {
    const options = glassTitle($r('app.string.app_name'));
    options.enableComponentSafeArea = false;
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
  sectionTabs() {
    Row() {
      Tabs({ index: $$this.section }) {
        TabContent() { Column() {}.height(0) }
          .tabBar(SubTabBarStyle.of($r('app.string.illustrations')).selectedMode(SelectedMode.BOARD)
            .board({ borderRadius: 20 }).padding({ left: 12, right: 12, top: 0, bottom: 0 }))
        TabContent() { Column() {}.height(0) }
          .tabBar(SubTabBarStyle.of($r('app.string.manga')).selectedMode(SelectedMode.BOARD)
            .board({ borderRadius: 20 }).padding({ left: 12, right: 12, top: 0, bottom: 0 }))
      }.barMode(BarMode.Fixed).barWidth('100%').barHeight(40, true)
        .barBackgroundColor(Color.Transparent).barBackgroundBlurStyle(BlurStyle.COMPONENT_THICK)
        .width(Math.max(1, Math.min(320, this.pageWidth - 32))).height(40).borderRadius(20).clip(true)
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
        onTag: (tag: string) => { this.paths.clear(); this.input = tag; this.query = tag; this.selected = 3; },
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
            Swiper() {
              Feed({ operation: 'recommended', scroller: this.illustrations, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 0 && this.section === 0,
                onOpen: (item: Artwork) => this.open(item) })
              Feed({ operation: 'manga', scroller: this.manga, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 0 && this.section === 1,
                onOpen: (item: Artwork) => this.open(item) })
            }.index(this.section).loop(false).indicator(false).cachedCount(1)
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
            Column() {
              Search({ value: this.input, placeholder: $r('app.string.search') })
                .onChange((value: string) => { this.input = value; })
                .onSubmit((value: string) => { this.query = value; }).margin(16)
              Feed({ operation: 'search', scroller: this.search, word: this.query, epoch: this.epoch, active: this.selected === 3,
                onOpen: (item: Artwork) => this.open(item) }).layoutWeight(1)
            }.width('100%').height('100%').padding({ top: this.headerGap() })
          }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.magnifyingglass')) }, $r('app.string.search_tab')))
          TabContent() {
            Account({ scroller: this.account, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 4,
              onProfile: (id: string, name: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: name } as UserRoute }),
              onBookmarks: () => this.paths.pushPath({ name: 'bookmarks' }), onFollowing: () => { this.selected = 2; },
              onAbout: () => this.paths.pushPath({ name: 'about' }), onWebLogin: () => this.paths.pushPath({ name: 'login' }),
              onChanged: () => { this.paths.clear(); ++this.epoch; } })
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.person')) }, $r('app.string.account')))
        }.barOverlap(true).vertical(false)
          .barFloatingStyle({
            barWidth: { smallWidth: 300, mediumWidth: 340, largeWidth: 360 }, barBottomMargin: 8,
            systemMaterialEffect: {
              materialType: hdsMaterial.MaterialType.ADAPTIVE,
              materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
            }
          })
          .onChange((index: number) => { this.selected = index; }).width('100%').height('100%').clip(false)
        if (this.selected === 0) {
          GlassIconButton({ glyph: $r('sys.symbol.bookmark'), label: $r('app.string.bookmarks'), buttonSize: 56,
            onAction: () => this.paths.pushPath({ name: 'bookmarks' }) }).margin({ right: 16, bottom: 104 })
        }
      }.width('100%').height('100%')
        .onAreaChange((_old: Area, area: Area) => { this.contentTop = Number(area.globalPosition.y); this.pageWidth = Number(area.width); })
    }.titleBar(this.header()).titleMode(HdsNavigationTitleMode.MINI).hideBackButton(true)
      .mode(NavigationMode.Auto).navDestination(this.destination)
      .width('100%').height('100%').backgroundColor($r('sys.color.ohos_id_color_background'))
  }
}
