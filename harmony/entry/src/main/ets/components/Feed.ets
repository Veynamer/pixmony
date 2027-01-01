import { Artwork, RequestArgs } from '../model/Models';
import { ArtworkSource } from '../model/ArtworkSource';
import { FeedModel, FeedState } from '../model/FeedModel';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';

@Component
export struct Feed {
  @Prop operation: string = 'recommended';
  @Prop @Watch('invalidate') epoch: number = 0;
  @Prop @Watch('activate') active: boolean = true;
  @Prop @Watch('invalidate') word: string = '';
  @Prop userId: string = '';
  @Prop artworkId: string = '';
  @Prop topInset: number = 16;
  @Prop bottomInset: number = 96;
  onOpen: (item: Artwork) => void = () => {};
  @State private busy: boolean = false;
  @State private refreshing: boolean = false;
  @State private error: boolean = false;
  @State private count: number = 0;
  @State private columns: string = '1fr 1fr';
  private source: ArtworkSource = new ArtworkSource();
  private rows: Artwork[] = [];
  private model: FeedModel = new FeedModel((operation: string, args: RequestArgs) => Client.shared.feed(operation, args),
    (state: FeedState) => {
      this.busy = state.busy; this.error = state.failed; this.count = state.items.length;
      if (this.rows !== state.items) { this.rows = state.items; this.source.replace(state.items); }
      if (!state.busy) this.refreshing = false;
    });

  aboutToAppear(): void { this.invalidate(); }
  aboutToDisappear(): void { this.model.dispose(); }
  private activate(): void {
    this.model.activate(this.active && Client.shared.signedIn() && (this.operation !== 'search' || this.word.trim().length > 0));
  }
  private invalidate(): void {
    this.model.activate(false);
    this.model.reset(this.operation, { word: this.word.trim(), userId: this.userId || undefined, id: this.artworkId || undefined });
    this.activate();
  }
  @Builder
  status() {
    if (!Client.shared.signedIn()) {
      Text($r('app.string.login_required')).fontColor($r('sys.color.ohos_id_color_text_secondary')).padding(16)
    } else if (this.busy && this.count === 0) {
      LoadingProgress().width(40).height(40).accessibilityText($r('app.string.loading'))
    } else if (this.error) {
      Text($r('app.string.request_failed')).fontColor($r('sys.color.ohos_id_color_text_secondary')).padding(16)
      Button($r('app.string.retry')).onClick(() => this.model.retry())
    } else if (this.count === 0) {
      Text($r('app.string.empty')).fontColor($r('sys.color.ohos_id_color_text_secondary')).padding(16)
    }
  }
  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column({ space: 8 }) {
      if (this.count === 0) { Column() { this.status() }.padding({ top: this.topInset }) }
      Refresh({ refreshing: $$this.refreshing }) {
        Grid() {
          LazyForEach(this.source, (item: Artwork) => {
            GridItem() {
              Column({ space: 4 }) {
                Stack({ alignContent: Alignment.BottomEnd }) {
                  ArtworkImage({ src: item.preview }).aspectRatio(1)
                  if (item.pageCount > 1) {
                    Text(item.pageCount.toString()).fontSize(12).padding(6).margin(6)
                      .backgroundColor($r('sys.color.ohos_id_color_background')).borderRadius(8)
                  }
                }
                Text(item.title).fontSize($r('sys.float.ohos_id_text_size_body1')).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                Text(item.author).fontSize($r('sys.float.ohos_id_text_size_body2'))
                  .fontColor($r('sys.color.ohos_id_color_text_secondary')).maxLines(1).width('100%')
              }.onClick(() => this.onOpen(item)).accessibilityGroup(true)
                .accessibilityText(item.title + ', ' + item.author).focusable(true)
            }
          }, (item: Artwork) => item.id)
        }.columnsTemplate(this.columns).columnsGap(8).rowsGap(16).cachedCount(2)
          .contentStartOffset(this.topInset).contentEndOffset(this.bottomInset)
          .width('100%').height('100%')
          .onScrollIndex((_first: number, last: number) => this.model.visible(last))
          .onReachEnd(() => this.model.visible(this.count - 1))
          .onAreaChange((_old: Area, area: Area) => {
            const width = Number(area.width);
            this.columns = width >= 840 ? '1fr 1fr 1fr 1fr' : width >= 600 ? '1fr 1fr 1fr' : '1fr 1fr';
          })
      }.layoutWeight(1).onRefreshing(() => { this.model.refresh(); if (!this.busy) this.refreshing = false; })
      if (this.count > 0 && this.error) { Column() { this.status() }.padding({ bottom: this.bottomInset }) }
      }.width('100%').height('100%').padding({ left: 16, right: 16 })
      if (this.count > 0 && this.busy && !this.refreshing) {
        LoadingProgress().width(24).height(24).accessibilityText($r('app.string.loading'))
          .margin({ bottom: this.bottomInset + 8 }).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
      }
    }.width('100%').height('100%')
  }
}
