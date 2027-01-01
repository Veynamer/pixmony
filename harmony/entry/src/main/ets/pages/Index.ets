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
  private paths: NavPathStack = new NavPathStack();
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
  private open(item: Artwork): void { this.paths.pushPath({ name: 'artwork', param: item }); }
  private header(): HdsNavigationTitleBarOptions {
    const options = glassTitle($r('app.string.app_name'));
    options.content = {
      title: { mainTitle: $r('app.string.app_name') },
      menu: { value: [{ content: { icon: new SymbolGlyphModifier($r('sys.symbol.magnifyingglass'))
        .fontColor([$r('sys.color.ohos_id_color_text_primary')]),
        label: $r('app.string.search_tab'), action: () => { this.selected = 3; } } }] }
    };
    return options;
  }
  private currentScroller(): Scroller {
    if (this.selected === 0) return this.section === 0 ? this.illustrations : this.manga;
    if (this.selected === 1) return this.ranking;
    if (this.selected === 2) return this.following;
    if (this.selected === 3) return this.search;
    return this.account;
  }
  @Builder
  destination(name: string, param: Object) {
    if (name === 'login') {
      WebLogin({ onComplete: () => { this.paths.pop(); ++this.epoch; } })
    }
    if (name === 'artwork') {
      Detail({ item: param as Artwork, onBookmarkChanged: () => { ++this.epoch; },
        onBack: () => this.paths.pop(), onHome: () => { this.paths.clear(); this.selected = 0; },
        onAuthor: (id: string, author: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: author } as UserRoute }),
        onTag: (tag: string) => { this.paths.clear(); this.input = tag; this.query = tag; this.selected = 3; },
        onRelated: (id: string) => this.paths.pushPath({ name: 'related', param: id }) })
    }
    if (name === 'user') { UserPage({ route: param as UserRoute, epoch: this.epoch, onOpen: (item: Artwork) => this.open(item) }) }
    if (name === 'bookmarks') {
      HdsNavDestination() {
        Feed({ operation: 'bookmarks', epoch: this.epoch, bottomInset: 16, onOpen: (item: Artwork) => this.open(item) })
      }.titleBar(glassTitle($r('app.string.bookmarks')))
    }
    if (name === 'related') {
      HdsNavDestination() {
        Feed({ operation: 'related', artworkId: param as string, epoch: this.epoch, bottomInset: 16,
          onOpen: (item: Artwork) => this.open(item) })
      }.titleBar(glassTitle($r('app.string.related_works')))
    }
    if (name === 'about') { About() }
  }
  build() {
    HdsNavigation(this.paths) {
      Stack({ alignContent: Alignment.BottomEnd }) {
        HdsTabs({ barPosition: BarPosition.End, index: this.selected }) {
          TabContent() {
            Tabs({ index: $$this.section }) {
              TabContent() {
                Feed({ operation: 'recommended', scroller: this.illustrations, topInset: 64, epoch: this.epoch, active: this.selected === 0 && this.section === 0,
                  onOpen: (item: Artwork) => this.open(item) })
              }.tabBar(SubTabBarStyle.of($r('app.string.illustrations')).padding({ left: 8, right: 8, top: 0, bottom: 0 }))
              TabContent() {
                Feed({ operation: 'manga', scroller: this.manga, topInset: 64, epoch: this.epoch, active: this.selected === 0 && this.section === 1,
                  onOpen: (item: Artwork) => this.open(item) })
              }.tabBar(SubTabBarStyle.of($r('app.string.manga')).padding({ left: 8, right: 8, top: 0, bottom: 0 }))
            }.barMode(BarMode.Fixed).barWidth('100%').barHeight(48).barOverlap(true)
              .barBackgroundColor(Color.Transparent).barBackgroundBlurStyle(BlurStyle.COMPONENT_THICK)
              .width('100%').height('100%').clip(false)
          }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.house')) }, $r('app.string.home_tab')))
          TabContent() {
            Feed({ operation: 'ranking', scroller: this.ranking, epoch: this.epoch, active: this.selected === 1,
              onOpen: (item: Artwork) => this.open(item) })
          }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.ranking')) }, $r('app.string.ranking')))
          TabContent() {
            Feed({ operation: 'following', scroller: this.following, epoch: this.epoch, active: this.selected === 2,
              onOpen: (item: Artwork) => this.open(item) })
          }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.heart')) }, $r('app.string.new_tab')))
          TabContent() {
            Column() {
              Search({ value: this.input, placeholder: $r('app.string.search') })
                .onChange((value: string) => { this.input = value; })
                .onSubmit((value: string) => { this.query = value; }).margin(16)
              Feed({ operation: 'search', scroller: this.search, word: this.query, epoch: this.epoch, active: this.selected === 3,
                onOpen: (item: Artwork) => this.open(item) }).layoutWeight(1)
            }.width('100%').height('100%')
          }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.magnifyingglass')) }, $r('app.string.search_tab')))
          TabContent() {
            Account({ scroller: this.account, epoch: this.epoch, active: this.selected === 4,
              onProfile: (id: string, name: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: name } as UserRoute }),
              onBookmarks: () => this.paths.pushPath({ name: 'bookmarks' }), onFollowing: () => { this.selected = 2; },
              onAbout: () => this.paths.pushPath({ name: 'about' }), onWebLogin: () => this.paths.pushPath({ name: 'login' }),
              onChanged: () => { this.paths.clear(); ++this.epoch; } })
          }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.person')) }, $r('app.string.account')))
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
    }.titleBar(this.header()).titleMode(HdsNavigationTitleMode.MINI).hideBackButton(true)
      .bindToScrollable([this.currentScroller()])
      .mode(NavigationMode.Auto).navDestination(this.destination)
      .width('100%').height('100%').backgroundColor($r('sys.color.ohos_id_color_background'))
  }
}
