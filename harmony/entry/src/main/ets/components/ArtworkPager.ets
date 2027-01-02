import { HdsNavDestination } from '@kit.UIDesignKit';
import { Artwork, WorkSeries } from '../model/Models';
import { ArtworkRoute } from '../model/ArtworkNavigation';
import { Detail } from './Detail';

@Component
export struct ArtworkPager {
  route: ArtworkRoute = { items: [], index: 0 };
  onBookmarkChanged: () => void = () => {};
  onAuthor: (id: string, name: string) => void = () => {};
  onTag: (tag: string) => void = () => {};
  onOpen: (item: Artwork) => void = () => {};
  onSeries: (series: WorkSeries) => void = () => {};
  onComments: (id: string) => void = () => {};
  onLink: (url: string) => void = () => {};
  onBack: () => void = () => {};
  onHome: () => void = () => {};
  @State private selected: number = 0;
  @State private active: boolean = true;
  @State private locked: boolean = false;
  aboutToAppear(): void { this.selected = Math.max(0, Math.min(this.route.index, this.route.items.length - 1)); }
  build() {
    HdsNavDestination() {
      Swiper() {
        ForEach(this.route.items, (item: Artwork, index: number) => {
          if (Math.abs(this.selected - index) <= 1) {
            Detail({ item: item, active: this.active && this.selected === index, onBookmarkChanged: this.onBookmarkChanged,
              onAuthor: this.onAuthor, onTag: this.onTag, onOpen: this.onOpen, onSeries: this.onSeries, onComments: this.onComments,
              onLink: this.onLink, onBack: this.onBack, onHome: this.onHome,
              onInteraction: (locked: boolean) => { if (index === this.selected) this.locked = locked; } })
          } else { Blank().width('100%').height('100%') }
        }, (item: Artwork) => item.id)
      }.index(this.selected).loop(false).indicator(false).cachedCount(1).disableSwipe(this.locked).duration(260)
        .onChange((index: number) => { this.locked = false; this.selected = index; })
        .width('100%').height('100%')
    }.hideTitleBar(true).onShown(() => { this.active = true; }).onHidden(() => { this.active = false; this.locked = false; })
  }
}
