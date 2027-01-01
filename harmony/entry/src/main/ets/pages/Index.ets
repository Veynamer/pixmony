import { HdsTabs, HdsNavigation, HdsNavDestination, HdsNavigationTitleMode, hdsMaterial } from '@kit.UIDesignKit';
import { CommonModifier, SymbolGlyphModifier } from '@kit.ArkUI';
import { WebLogin } from '../components/WebLogin';
import { Artwork } from '../model/Models';
import { Feed } from '../components/Feed';
import { Account } from '../components/Account';
import { Detail } from '../components/Detail';
import { UserPage, UserRoute } from '../components/UserPage';
import { About } from '../components/About';
import { glassTitle } from '../components/NativeStyle';

@Entry
@Component
struct Index {
  private paths: NavPathStack = new NavPathStack();
  @State private selected: number = 0;
  @State private section: number = 0;
  @State private epoch: number = 0;
  @State private input: string = '';
  @State private query: string = '';
  private topBar: CommonModifier = new CommonModifier().borderRadius(24).clip(true).margin({ top: 8 });
  private open(item: Artwork): void { this.paths.pushPath({ name: 'artwork', param: item }); }
  @Builder
  destination(name: string, param: Object) {
    if (name === 'login') {
      WebLogin({ onComplete: () => { this.paths.pop(); ++this.epoch; } })
    }
    if (name === 'artwork') {
      Detail({ item: param as Artwork, onBookmarkChanged: () => { ++this.epoch; },
        onBack: () => this.paths.pop(), onHome: () => this.paths.clear(),
        onAuthor: (id: string, author: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: author } as UserRoute }),
        onTag: (tag: string) => { this.paths.clear(); this.input = tag; this.query = tag; this.selected = 1; },
        onRelated: (id: string) => this.paths.pushPath({ name: 'related', param: id }) })
    }
    if (name === 'user') { UserPage({ route: param as UserRoute, epoch: this.epoch, onOpen: (item: Artwork) => this.open(item) }) }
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
      HdsTabs({ barPosition: BarPosition.End, index: this.selected }) {
        TabContent() {
          Tabs({ index: $$this.section, barModifier: this.topBar }) {
            TabContent() {
              Feed({ operation: 'recommended', topInset: 64, epoch: this.epoch, active: this.selected === 0 && this.section === 0,
                onOpen: (item: Artwork) => this.open(item) })
            }.tabBar(SubTabBarStyle.of($r('app.string.recommended')).padding({ left: 8, right: 8, top: 0, bottom: 0 })
              .selectedMode(SelectedMode.BOARD).board({ borderRadius: 20 }))
            TabContent() {
              Feed({ operation: 'ranking', topInset: 64, epoch: this.epoch, active: this.selected === 0 && this.section === 1,
                onOpen: (item: Artwork) => this.open(item) })
            }.tabBar(SubTabBarStyle.of($r('app.string.ranking')).padding({ left: 8, right: 8, top: 0, bottom: 0 })
              .selectedMode(SelectedMode.BOARD).board({ borderRadius: 20 }))
            TabContent() {
              Feed({ operation: 'following', topInset: 64, epoch: this.epoch, active: this.selected === 0 && this.section === 2,
                onOpen: (item: Artwork) => this.open(item) })
            }.tabBar(SubTabBarStyle.of($r('app.string.following')).padding({ left: 8, right: 8, top: 0, bottom: 0 })
              .selectedMode(SelectedMode.BOARD).board({ borderRadius: 20 }))
          }.barMode(BarMode.Fixed).barWidth('92%').barHeight(44).barOverlap(true)
            .barBackgroundColor(Color.Transparent).barBackgroundBlurStyle(BlurStyle.COMPONENT_THICK)
            .width('100%').height('100%')
        }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.house')) }, $r('app.string.illustrations')))
        TabContent() {
          Column() {
            Search({ value: this.input, placeholder: $r('app.string.search') })
              .onChange((value: string) => { this.input = value; })
              .onSubmit((value: string) => { this.query = value; }).margin(16)
            Feed({ operation: 'search', word: this.query, epoch: this.epoch, active: this.selected === 1,
              onOpen: (item: Artwork) => this.open(item) }).layoutWeight(1)
          }.width('100%').height('100%')
        }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.magnifyingglass')) }, $r('app.string.search_tab')))
        TabContent() {
          Feed({ operation: 'bookmarks', epoch: this.epoch, active: this.selected === 2,
            onOpen: (item: Artwork) => this.open(item) })
        }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.bookmark')) }, $r('app.string.bookmarks')))
        TabContent() {
          Account({ epoch: this.epoch, active: this.selected === 3,
            onProfile: (id: string, name: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: name } as UserRoute }),
            onBookmarks: () => { this.selected = 2; },
            onFollowing: () => { this.section = 2; this.selected = 0; },
            onAbout: () => this.paths.pushPath({ name: 'about' }), onWebLogin: () => this.paths.pushPath({ name: 'login' }), onChanged: () => { this.paths.clear(); ++this.epoch; } })
        }.tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.person')) }, $r('app.string.account')))
      }.barOverlap(true).vertical(false)
        .barFloatingStyle({
          barWidth: { smallWidth: 300, mediumWidth: 340, largeWidth: 360 }, barBottomMargin: 8,
          systemMaterialEffect: {
            materialType: hdsMaterial.MaterialType.ADAPTIVE,
            materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
          }
        })
        .onChange((index: number) => { this.selected = index; }).width('100%').height('100%')
    }.titleBar(glassTitle($r('app.string.app_name'))).titleMode(HdsNavigationTitleMode.MINI)
      .mode(NavigationMode.Auto).navDestination(this.destination)
      .width('100%').height('100%').backgroundColor($r('sys.color.ohos_id_color_background'))
  }
}
