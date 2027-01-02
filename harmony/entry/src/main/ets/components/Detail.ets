import { HdsNavDestination } from '@kit.UIDesignKit';
import { LengthMetrics } from '@kit.ArkUI';
import { Artwork } from '../model/Models';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';
import { ArtworkViewer } from './ArtworkViewer';
import { Caption } from './Caption';
import { glassTitle } from './NativeStyle';
import { GlassIconButton } from './GlassIconButton';
import { DownloadQueue } from '../services/DownloadQueue';
import { SettingsStore } from '../services/SettingsStore';
import { DownloadSheet } from './DownloadSheet';

@Component
export struct Detail {
  @Prop item: Artwork;
  onBookmarkChanged: () => void = () => {};
  onAuthor: (id: string, name: string) => void = () => {};
  onTag: (tag: string) => void = () => {};
  onRelated: (id: string) => void = () => {};
  onBack: () => void = () => {};
  onHome: () => void = () => {};
  @State private artwork: Artwork | undefined = undefined;
  @State private busy: boolean = false;
  @State private loading: boolean = false;
  @State private failed: boolean = false;
  @State private selected: number = 0;
  @State private fullscreen: boolean = false;
  @State private saving: boolean = false;
  @State private controlsVisible: boolean = true;
  private controlsTimer: number = -1;
  @State private downloadSheet: boolean = false;
  private sequence: number = 0;
  private lifetime: number = 0;
  private visible: boolean = false;

  aboutToAppear(): void { ++this.lifetime; this.saving = false; this.artwork = this.item; this.load(); this.showControls(); }
  aboutToDisappear(): void { ++this.lifetime; ++this.sequence; this.clearTimer(); }
  private clearTimer(): void {
    if (this.controlsTimer !== -1) { clearTimeout(this.controlsTimer); this.controlsTimer = -1; }
  }
  private showControls(): void {
    this.clearTimer(); this.controlsVisible = true;
    if (!SettingsStore.shared.bool('autoHidePreviewControls', true)) return;
    this.controlsTimer = setTimeout(() => { this.controlsVisible = false; this.controlsTimer = -1; }, 3500);
  }
  private original(): string { return this.artwork?.originalPages[this.selected] ?? ''; }
  private requestDownload(): void {
    if (this.saving || this.loading || !this.artwork) return;
    if (this.artwork.pageCount > 1) this.downloadSheet = true; else this.save([0]);
  }
  private async save(indices: number[]): Promise<void> {
    if (this.saving) return;
    const seq = this.lifetime; this.saving = true; this.downloadSheet = false;
    try {
      // 保存前重新获取完整元数据，不复用缩略图缓存或根据文件名猜测原图地址。
      const page = await Client.shared.feed('detail', { id: this.item.id });
      const artwork = page.items[0];
      if (seq !== this.lifetime || !artwork || artwork.id !== this.item.id) return;
      this.artwork = artwork;
      const animation = artwork.type === 'ugoira' ? await Client.shared.ugoira(artwork.id) : undefined;
      if (seq !== this.lifetime || !this.visible) return;
      const count = await DownloadQueue.shared.enqueue(artwork, indices, animation);
      if (seq === this.lifetime && this.visible) this.getUIContext().getPromptAction().showToast({
        message: count > 0 ? $r('app.string.download_add_to_queue') : $r('app.string.download_no_new_tasks') });
    } catch (_) {
      if (seq === this.lifetime && this.visible) this.getUIContext().getPromptAction().showToast({ message: $r('app.string.save_failed') });
    } finally { if (seq === this.lifetime) this.saving = false; }
  }
  @Builder
  downloadPicker() {
    if (this.artwork) { DownloadSheet({ artwork: this.artwork, onDownload: (pages: number[]) => { this.save(pages); } }) }
  }
  private async load(): Promise<void> {
    const seq = ++this.sequence;
    this.loading = true; this.failed = false;
    try {
      const page = await Client.shared.feed('detail', { id: this.item.id });
      if (seq === this.sequence && page.items.length > 0) { this.artwork = page.items[0]; Client.shared.recordHistory(this.artwork).catch(() => {}); }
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
    ArtworkViewer({ pages: this.artwork?.pages ?? [], originalPages: this.artwork?.originalPages ?? [], mediumPages: this.artwork?.mediumPages ?? [], initialPage: this.selected,
      onPageChanged: (index: number) => { this.selected = index; }, onClose: () => { this.fullscreen = false; } })
  }
  @Builder
  topControls() {
    Stack() {
      Row({ space: 8 }) {
        GlassIconButton({ glyph: $r('sys.symbol.arrow_left'), label: $r('app.string.go_back'), onAction: this.onBack })
        GlassIconButton({ glyph: $r('sys.symbol.house'), label: $r('app.string.go_home'), onAction: this.onHome })
        Blank()
        GlassIconButton({ glyph: $r('sys.symbol.more'), label: $r('app.string.more_actions') })
          .bindMenu([
            { value: $r('app.string.open_viewer'), action: () => { this.fullscreen = true; } },
            { value: $r('app.string.download_current'), action: () => { this.save([this.selected]); } }
          ])
      }.width('100%')
      Text((this.selected + 1).toString() + ' / ' + (this.artwork?.pages.length ?? 1).toString())
        .fontWeight(FontWeight.Medium).padding({ left: 14, right: 14, top: 10, bottom: 10 })
        .borderRadius(24).backgroundBlurStyle(BlurStyle.COMPONENT_THICK).accessibilityDescription($r('app.string.pages'))
    }.width('100%').padding(12).layoutGravity(LocalizedAlignment.TOP)
      .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))
  }
  @Builder
  actionBar() {
    Row({ space: 4 }) {
      GlassIconButton({ glyph: $r('sys.symbol.arrow_down_to_line'), label: $r('app.string.artwork_download_pages'),
        glass: false, working: this.saving, available: !this.loading && this.original().length > 0, onAction: () => this.requestDownload() })
      GlassIconButton({ glyph: this.artwork?.bookmarked ? $r('sys.symbol.heart_fill') : $r('sys.symbol.heart'),
        label: this.artwork?.bookmarked ? $r('app.string.bookmark_remove') : $r('app.string.bookmark_add'),
        glass: false, marked: this.artwork?.bookmarked ?? false, working: this.busy, available: !this.loading,
        onAction: () => this.bookmark() })
    }.padding(4).borderRadius(28).backgroundColor(Color.Transparent)
      .backgroundBlurStyle(BlurStyle.COMPONENT_THICK).clip(true)
      .margin({ bottom: 16 }).layoutGravity(LocalizedAlignment.BOTTOM)
  }
  @Builder
  stat(icon: Resource, value: string, label: Resource) {
    Row({ space: 4 }) {
      SymbolGlyph(icon).fontSize(16).fontColor([$r('sys.color.ohos_id_color_text_secondary')])
      Text(value).fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
    }.accessibilityGroup(true).accessibilityDescription(label)
  }
  build() {
    HdsNavDestination() {
      Stack({ alignContent: Alignment.Bottom }) {
        Scroll() {
          Column({ space: 20 }) {
            if (this.artwork && this.artwork.pages.length > 0) {
              Stack({ alignContent: Alignment.BottomEnd }) {
                Swiper() {
                  ForEach(this.artwork.pages, (src: string, index: number) => {
                    if (Math.abs(index - this.selected) <= 1) {
                      ArtworkImage({ src: SettingsStore.shared.text('previewImageQuality', 'original') === 'original' ? (this.artwork?.originalPages[index] || src) : SettingsStore.shared.text('previewImageQuality') === 'medium' ? (this.artwork?.mediumPages?.[index] || src) : src,
                        large: true, original: SettingsStore.shared.text('previewImageQuality', 'original') === 'original' && !!this.artwork?.originalPages[index] })
                        .onClick(() => { if (SettingsStore.shared.bool('tapImageToOpenFullResolutionPreview', true)) this.fullscreen = true; })
                        .accessibilityText($r('app.string.open_viewer')).focusable(true)
                    } else { Blank().width('100%').height('100%') }
                  }, (src: string, index: number) => index.toString() + src)
                }.index(this.selected).loop(false).indicator(false).cachedCount(1)
                  .onChange((index: number) => { this.selected = index; })
                  .width('100%').aspectRatio(this.artwork.width > 0 && this.artwork.height > 0 ? this.artwork.width / this.artwork.height : 1)
              }.width('100%')
            }
            Column({ space: 16 }) {
              Text(this.artwork?.title ?? this.item.title).fontSize($r('sys.float.ohos_id_text_size_headline6'))
                .fontWeight(FontWeight.Bold).width('100%').copyOption(CopyOptions.InApp)
              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
                this.stat($r('sys.symbol.eye'), (this.artwork?.views ?? 0).toString(), $r('app.string.views'))
                this.stat($r('sys.symbol.heart'), (this.artwork?.bookmarks ?? 0).toString(), $r('app.string.bookmarks'))
                Text((this.artwork?.created ?? '').slice(0, 10)).fontSize($r('sys.float.ohos_id_text_size_body2'))
                  .fontColor($r('sys.color.ohos_id_color_text_secondary'))
              }.width('100%')
              Flex({ direction: FlexDirection.Row, wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start,
                alignItems: ItemAlign.Center, alignContent: FlexAlign.Start,
                space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) } }) {
                ForEach(this.artwork?.tags ?? [], (tag: string) => {
                  Button('#' + tag, { type: ButtonType.Capsule, controlSize: ControlSize.SMALL }).fontSize(14)
                    .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
                    .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                    .constraintSize({ minHeight: 32, maxWidth: '100%' }).flexShrink(0)
                    .backgroundColor($r('sys.color.ohos_id_color_component_normal'))
                    .fontColor($r('sys.color.ohos_id_color_text_primary')).onClick(() => this.onTag(tag))
                }, (tag: string) => tag)
              }.width('100%')
              Row({ space: 12 }) {
                if (this.artwork?.avatar) {
                  ArtworkImage({ src: this.artwork?.avatar ?? '' }).width(48).height(48).borderRadius(24).clip(true)
                } else { SymbolGlyph($r('sys.symbol.person')).fontSize(48) }
                Column({ space: 4 }) {
                  Text(this.artwork?.author ?? this.item.author).fontWeight(FontWeight.Medium).maxLines(2)
                  Text('ID: ' + (this.artwork?.userId ?? this.item.userId)).fontSize($r('sys.float.ohos_id_text_size_body2'))
                    .fontColor($r('sys.color.ohos_id_color_text_secondary'))
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16)
              }.padding(16).width('100%').borderRadius(16).backgroundColor($r('sys.color.ohos_id_color_component_normal'))
                .onClick(() => this.onAuthor(this.item.userId, this.item.author)).focusable(true).accessibilityGroup(true)
              if (this.artwork?.caption) { Caption({ html: this.artwork?.caption ?? '' }) }
              Text('ID: ' + this.item.id).fontSize(12).fontColor($r('sys.color.ohos_id_color_text_secondary')).copyOption(CopyOptions.InApp)
              if (this.artwork?.type === 'ugoira') { Text($r('app.string.ugoira_preview')) }
              if (this.loading) { LoadingProgress().width(24).height(24) }
              if (this.failed) {
                Text($r('app.string.request_failed'))
                Button($r('app.string.retry')).enabled(!this.busy).onClick(() => this.load())
              }
              Button($r('app.string.related_works')).onClick(() => this.onRelated(this.item.id)).width('100%')
            }.width('100%').padding({ left: 16, right: 16, bottom: 112 }).alignItems(HorizontalAlign.Start)
          }.width('100%')
        }.width('100%').height('100%')
        if (this.controlsVisible) { this.topControls() }
        this.actionBar()
      }.width('100%').height('100%')
        .onTouch((event: TouchEvent) => { if (event.type === TouchType.Down) this.showControls(); })
        .bindContentCover($$this.fullscreen, this.viewer)
        .bindSheet($$this.downloadSheet, this.downloadPicker, { height: SheetSize.LARGE, showClose: true })
    }.titleBar(glassTitle(this.item.title)).hideTitleBar(true)
      .onShown(() => { this.visible = true; }).onHidden(() => { this.visible = false; this.downloadSheet = false; })
  }
}
