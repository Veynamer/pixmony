import { HdsNavDestination } from '@kit.UIDesignKit';
import { Artwork } from '../model/Models';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';
import { ArtworkViewer } from './ArtworkViewer';
import { Caption } from './Caption';
import { glassTitle } from './NativeStyle';

@Component
export struct Detail {
  @Prop item: Artwork;
  onBookmarkChanged: () => void = () => {};
  onAuthor: (id: string, name: string) => void = () => {};
  onTag: (tag: string) => void = () => {};
  onRelated: (id: string) => void = () => {};
  @State private artwork: Artwork | undefined = undefined;
  @State private busy: boolean = false;
  @State private loading: boolean = false;
  @State private failed: boolean = false;
  @State private selected: number = 0;
  @State private fullscreen: boolean = false;
  @State private previewHeight: number = 400;
  private sequence: number = 0;

  aboutToAppear(): void { this.artwork = this.item; this.load(); }
  aboutToDisappear(): void { ++this.sequence; }
  private async load(): Promise<void> {
    const seq = ++this.sequence;
    this.loading = true; this.failed = false;
    try {
      const page = await Client.shared.feed('detail', { id: this.item.id });
      if (seq === this.sequence && page.items.length > 0) this.artwork = page.items[0];
    } catch (_) { if (seq === this.sequence) this.failed = true; }
    finally { if (seq === this.sequence) this.loading = false; }
  }
  private async bookmark(): Promise<void> {
    if (this.busy || this.loading || !this.artwork) return;
    const seq = this.sequence;
    this.busy = true; this.failed = false;
    try {
      const old = this.artwork;
      await Client.shared.bookmark(old);
      if (seq !== this.sequence) return;
      const copy = JSON.parse(JSON.stringify(old)) as Artwork;
      copy.bookmarked = !old.bookmarked;
      copy.bookmarks = Math.max(0, old.bookmarks + (copy.bookmarked ? 1 : -1));
      this.artwork = copy; this.onBookmarkChanged();
    } catch (_) { if (seq === this.sequence) this.failed = true; }
    finally { if (seq === this.sequence) this.busy = false; }
  }
  @Builder
  viewer() {
    ArtworkViewer({ pages: this.artwork?.pages ?? [], initialPage: this.selected,
      onPageChanged: (index: number) => { this.selected = index; }, onClose: () => { this.fullscreen = false; } })
  }
  @Builder
  stat(icon: Resource, value: string, label: ResourceStr) {
    Row({ space: 4 }) {
      SymbolGlyph(icon).fontSize(16).fontColor([$r('sys.color.ohos_id_color_text_secondary')])
      Text(value).fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
    }.accessibilityGroup(true).accessibilityDescription(label)
  }
  build() {
    HdsNavDestination() {
      Column() {
        Scroll() {
          Column({ space: 20 }) {
            if (this.artwork && this.artwork.pages.length > 0) {
              Stack({ alignContent: Alignment.BottomEnd }) {
                Swiper() {
                  ForEach(this.artwork.pages, (src: string, index: number) => {
                    if (Math.abs(index - this.selected) <= 1) {
                      ArtworkImage({ src: src, large: true }).onClick(() => { this.fullscreen = true; })
                        .accessibilityText($r('app.string.open_viewer')).focusable(true)
                    } else { Blank().width('100%').height('100%') }
                  }, (src: string, index: number) => index.toString() + src)
                }.index(this.selected).loop(false).indicator(false).cachedCount(1)
                  .onChange((index: number) => { this.selected = index; })
                  .height(this.previewHeight).width('100%')
                if (this.artwork.pages.length > 1) {
                  Text((this.selected + 1).toString() + ' / ' + this.artwork.pages.length.toString())
                    .padding(8).margin(12).borderRadius(16).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
                }
              }.width('100%')
            }
            Column({ space: 16 }) {
              Text(this.artwork?.title ?? this.item.title).fontSize($r('sys.float.ohos_id_text_size_headline6'))
                .fontWeight(FontWeight.Bold).width('100%').copyOption(CopyOptions.InApp)
              Flex({ wrap: FlexWrap.Wrap }) {
                this.stat($r('sys.symbol.eye'), (this.artwork?.views ?? 0).toString(), $r('app.string.views'))
                this.stat($r('sys.symbol.heart'), (this.artwork?.bookmarks ?? 0).toString(), $r('app.string.bookmarks'))
                Text((this.artwork?.created ?? '').slice(0, 10)).fontSize($r('sys.float.ohos_id_text_size_body2'))
                  .fontColor($r('sys.color.ohos_id_color_text_secondary'))
              }.width('100%').justifyContent(FlexAlign.SpaceBetween)
              Row({ space: 12 }) {
                if (this.artwork?.avatar) {
                  ArtworkImage({ src: this.artwork?.avatar ?? '' }).width(48).height(48).borderRadius(24).clip(true)
                } else { SymbolGlyph($r('sys.symbol.person_crop_circle')).fontSize(48) }
                Column({ space: 4 }) {
                  Text(this.artwork?.author ?? this.item.author).fontWeight(FontWeight.Medium).maxLines(2)
                  Text($r('app.string.view_profile')).fontSize($r('sys.float.ohos_id_text_size_body2'))
                    .fontColor($r('sys.color.ohos_id_color_text_secondary'))
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16)
              }.padding(16).width('100%').borderRadius(16).backgroundColor($r('sys.color.ohos_id_color_component_normal'))
                .onClick(() => this.onAuthor(this.item.userId, this.item.author)).focusable(true).accessibilityGroup(true)
              if (this.artwork?.caption) { Caption({ html: this.artwork?.caption ?? '' }) }
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.artwork?.tags ?? [], (tag: string) => {
                  Button('#' + tag).type(ButtonType.Capsule).fontSize(14).margin({ right: 8, bottom: 8 })
                    .backgroundColor($r('sys.color.ohos_id_color_component_normal'))
                    .fontColor($r('sys.color.ohos_id_color_text_primary')).onClick(() => this.onTag(tag))
                }, (tag: string) => tag)
              }.width('100%')
              if (this.artwork?.type === 'ugoira') { Text($r('app.string.ugoira_preview')) }
              if (this.loading) { LoadingProgress().width(24).height(24) }
              if (this.failed) {
                Text($r('app.string.request_failed'))
                Button($r('app.string.retry')).enabled(!this.busy).onClick(() => this.load())
              }
              Button($r('app.string.related_works')).onClick(() => this.onRelated(this.item.id)).width('100%')
            }.width('100%').padding({ left: 16, right: 16, bottom: 24 }).alignItems(HorizontalAlign.Start)
          }.width('100%')
        }.layoutWeight(1).width('100%')
        Row({ space: 12 }) {
          Text('ID: ' + this.item.id).fontSize(12).fontColor($r('sys.color.ohos_id_color_text_secondary')).layoutWeight(1)
            .copyOption(CopyOptions.InApp)
          if (this.busy) { LoadingProgress().width(24).height(24) }
          Button(this.artwork?.bookmarked ? $r('app.string.bookmark_remove') : $r('app.string.bookmark_add'))
            .enabled(!this.busy && !this.loading).onClick(() => this.bookmark())
        }.padding(12).width('100%').backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
      }.width('100%').height('100%')
        .onAreaChange((_old: Area, area: Area) => { this.previewHeight = Math.min(640, Math.max(240, Number(area.height) * 0.65)); })
        .bindContentCover($$this.fullscreen, this.viewer)
    }.titleBar(glassTitle(this.item.title))
  }
}
