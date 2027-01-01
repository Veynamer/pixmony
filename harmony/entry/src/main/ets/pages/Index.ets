import { HdsTabs, hdsMaterial } from '@kit.UIDesignKit';
import { SymbolGlyphModifier } from '@kit.ArkUI';
import { WebLogin } from '../components/WebLogin';
import { Artwork } from '../model/Models';
import { Feed } from '../components/Feed';
import { Account } from '../components/Account';
import { Detail } from '../components/Detail';

@Entry
@Component
struct Index {
  private paths: NavPathStack = new NavPathStack();
  @State private selected: number = 0;
  @State private section: number = 0;
  @State private epoch: number = 0;
  @State private input: string = '';
  @State private query: string = '';
  private open(item: Artwork): void { this.paths.pushPath({ name: 'artwork', param: item }); }
  @Builder
  destination(name: string, param: Object) {
    if (name === 'login') {
      WebLogin({ onComplete: () => { this.paths.pop(); ++this.epoch; } })
    }
    if (name === 'artwork') { Detail({ item: param as Artwork, onBookmarkChanged: () => { ++this.epoch; } }) }
  }
  build() {
    Navigation(this.paths) {
      HdsTabs({ barPosition: BarPosition.End, index: this.selected }) {
        TabContent() {
          Tabs({ index: $$this.section }) {
            TabContent() {
              Feed({ operation: 'recommended', epoch: this.epoch, active: this.selected === 0 && this.section === 0,
                onOpen: (item: Artwork) => this.open(item) })
            }.tabBar($r('app.string.recommended'))
            TabContent() {
              Feed({ operation: 'ranking', epoch: this.epoch, active: this.selected === 0 && this.section === 1,
                onOpen: (item: Artwork) => this.open(item) })
            }.tabBar($r('app.string.ranking'))
            TabContent() {
              Feed({ operation: 'following', epoch: this.epoch, active: this.selected === 0 && this.section === 2,
                onOpen: (item: Artwork) => this.open(item) })
            }.tabBar($r('app.string.following'))
          }.barMode(BarMode.Scrollable).width('100%').height('100%')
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
          Account({ epoch: this.epoch, onWebLogin: () => this.paths.pushPath({ name: 'login' }), onChanged: () => { this.paths.clear(); ++this.epoch; } })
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
    }.title($r('app.string.app_name')).titleMode(NavigationTitleMode.Mini)
      .mode(NavigationMode.Auto).navDestination(this.destination)
      .width('100%').height('100%').backgroundColor($r('sys.color.ohos_id_color_background'))
  }
}
