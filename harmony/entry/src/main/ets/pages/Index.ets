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
    if (name === 'artwork') { Detail({ item: param as Artwork, onBookmarkChanged: () => { ++this.epoch; } }) }
  }
  build() {
    Navigation(this.paths) {
      Tabs({ barPosition: BarPosition.End, index: $$this.selected }) {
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
        }.tabBar($r('app.string.illustrations'))
        TabContent() {
          Column() {
            Search({ value: this.input, placeholder: $r('app.string.search') })
              .onChange((value: string) => { this.input = value; })
              .onSubmit((value: string) => { this.query = value; }).margin(16)
            Feed({ operation: 'search', word: this.query, epoch: this.epoch, active: this.selected === 1,
              onOpen: (item: Artwork) => this.open(item) }).layoutWeight(1)
          }.width('100%').height('100%')
        }.tabBar($r('app.string.search_tab'))
        TabContent() {
          Feed({ operation: 'bookmarks', epoch: this.epoch, active: this.selected === 2,
            onOpen: (item: Artwork) => this.open(item) })
        }.tabBar($r('app.string.bookmarks'))
        TabContent() {
          Account({ onChanged: () => { this.paths.clear(); ++this.epoch; } })
        }.tabBar($r('app.string.account'))
      }.barMode(BarMode.Fixed).width('100%').height('100%')
    }.title($r('app.string.app_name')).titleMode(NavigationTitleMode.Mini)
      .mode(NavigationMode.Auto).navDestination(this.destination)
      .width('100%').height('100%').backgroundColor($r('sys.color.ohos_id_color_background'))
  }
}
