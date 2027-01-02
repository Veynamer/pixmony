import { HdsNavDestination } from '@kit.UIDesignKit';
import { Artwork, Novel, CollectionRoute, WorkSeries } from '../model/Models';
import { SearchResultsFeed } from './SearchResultsFeed';
import { glassTitle } from './NativeStyle';

@Component
export struct UserCollectionPage {
  route: CollectionRoute = { operation: '', args: {}, title: '' };
  @Prop epoch: number = 0;
  onOpen: (item: Artwork) => void = () => {};
  onUser: (id: string, name: string) => void = () => {};
  onNovel: (novel: Novel) => void = () => {};
  onSeries: (series: WorkSeries) => void = () => {};
  @State private active: boolean = false;
  private edgeToEdge(): boolean {
    return ['user', 'bookmarks', 'relatedUsers'].includes(this.route.operation);
  }
  build() {
    HdsNavDestination() {
      SearchResultsFeed({ collection: this.route, filter: { target: '', sort: '', hideAi: false, startDate: '', endDate: '', bookmarkTag: '' },
        active: this.active, epoch: this.epoch, edgeToEdge: this.edgeToEdge(),
        onOpen: this.onOpen, onUser: this.onUser, onNovel: this.onNovel, onSeries: this.onSeries })
    }.titleBar(glassTitle(this.route.title)).onShown(() => { this.active = true; }).onHidden(() => { this.active = false; })
  }
}
