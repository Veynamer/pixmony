import { SettingsStore } from '../services/SettingsStore';
import { ArtworkImage } from './ArtworkImage';
import { GlassIconButton } from './GlassIconButton';

@Component
struct ZoomableArtwork {
  @Prop src: string = '';
  @Prop original: string = '';
  @Prop medium: string = '';
  @Prop quality: string = 'original';
  @Prop @Watch('reset') active: boolean = true;
  onZoom: (zoomed: boolean) => void = () => {};
  @State private zoomScale: number = 1;
  @State private x: number = 0;
  @State private y: number = 0;
  private initialScale: number = 1;
  private initialX: number = 0;
  private initialY: number = 0;
  private viewportWidth: number = 1;
  private viewportHeight: number = 1;
  private reset(): void { this.zoomScale = 1; this.x = 0; this.y = 0; this.onZoom(false); }
  private constrain(value: number, size: number): number {
    const limit = (this.zoomScale - 1) * size / 2;
    return Math.max(-limit, Math.min(limit, value));
  }
  build() {
    Stack() {
      Stack() {
        if (this.active && this.original && this.quality === 'original') {
          ArtworkImage({ src: this.original, large: true, original: true })
        } else { ArtworkImage({ src: this.quality === 'medium' ? (this.medium || this.src) : this.src, large: true }) }
      }.width('100%').height('100%')
        .scale({ x: this.zoomScale, y: this.zoomScale }).translate({ x: this.x, y: this.y })
    }.width('100%').height('100%').clip(true)
      .onAreaChange((_old: Area, area: Area) => { this.viewportWidth = Number(area.width); this.viewportHeight = Number(area.height); })
      .gesture(GestureGroup(GestureMode.Exclusive,
        TapGesture({ count: 2 }).onAction(() => {
          if (this.zoomScale > 1) this.reset(); else { this.zoomScale = 2; this.onZoom(true); }
        }),
        GestureGroup(GestureMode.Parallel,
          PinchGesture({ fingers: 2 })
            .onActionStart(() => { this.initialScale = this.zoomScale; })
            .onActionUpdate((event: GestureEvent) => {
              this.zoomScale = Math.max(1, Math.min(5, this.initialScale * event.scale));
              this.x = this.constrain(this.x, this.viewportWidth); this.y = this.constrain(this.y, this.viewportHeight);
              this.onZoom(this.zoomScale > 1);
            }),
          PanGesture({ fingers: 1 }).tag('image-pan')
            .onActionStart(() => { this.initialX = this.x; this.initialY = this.y; })
            .onActionUpdate((event: GestureEvent) => {
              if (this.zoomScale > 1) {
                this.x = this.constrain(this.initialX + event.offsetX, this.viewportWidth);
                this.y = this.constrain(this.initialY + event.offsetY, this.viewportHeight);
              }
            })
        )
      ))
      .onGestureJudgeBegin((info: GestureInfo) => {
        if (info.tag === 'image-pan' && this.zoomScale <= 1) return GestureJudgeResult.REJECT;
        return GestureJudgeResult.CONTINUE;
      })
  }
}

@Component
export struct ArtworkViewer {
  pages: string[] = [];
  originalPages: string[] = [];
  mediumPages: string[] = [];
  initialPage: number = 0;
  onClose: () => void = () => {};
  onPageChanged: (index: number) => void = () => {};
  @State private selected: number = 0;
  @State private quality: string = 'original';
  @State private zoomed: boolean = false;
  @State private controlsVisible: boolean = true;
  private controlsTimer: number = -1;
  private viewportWidth: number = 1;
  private swiper: SwiperController = new SwiperController();
  aboutToAppear(): void { this.selected = this.initialPage; this.quality = SettingsStore.shared.text('fullscreenImageQuality', 'original'); this.showControls(); }
  aboutToDisappear(): void { if (this.controlsTimer !== -1) clearTimeout(this.controlsTimer); }
  private showControls(): void {
    if (this.controlsTimer !== -1) clearTimeout(this.controlsTimer);
    this.controlsVisible = true;
    if (!SettingsStore.shared.bool('autoHidePreviewControls', true)) return;
    this.controlsTimer = setTimeout(() => { this.controlsVisible = false; this.controlsTimer = -1; }, 3500);
  }
  build() {
    WithTheme({ colorMode: ThemeColorMode.DARK }) {
    Stack() {
      Swiper(this.swiper) {
        ForEach(this.pages, (src: string, index: number) => {
          if (Math.abs(index - this.selected) <= 1) {
            ZoomableArtwork({ src: src, original: this.originalPages[index] ?? '', medium: this.mediumPages[index] ?? '',
              quality: this.quality, active: index === this.selected,
              onZoom: (value: boolean) => { if (index === this.selected) this.zoomed = value; } })
          } else { Blank().width('100%').height('100%') }
        }, (src: string, index: number) => index.toString() + src)
      }.index(this.selected).loop(false).indicator(false).cachedCount(1).disableSwipe(this.zoomed)
        .onChange((index: number) => { this.selected = index; this.zoomed = false; this.onPageChanged(index); })
        .width('100%').height('100%')
      if (this.controlsVisible && SettingsStore.shared.bool('fullscreenShowArrowButtons', true) && this.pages.length > 1) {
        Row() {
          GlassIconButton({ glyph: $r('sys.symbol.chevron_left'), label: $r('app.string.previous_page'), available: this.selected > 0,
            onAction: () => { this.swiper.showPrevious(); this.showControls(); } })
          Blank()
          GlassIconButton({ glyph: $r('sys.symbol.chevron_right'), label: $r('app.string.next_page'), available: this.selected < this.pages.length - 1,
            onAction: () => { this.swiper.showNext(); this.showControls(); } })
        }.width('100%').padding(12).hitTestBehavior(HitTestMode.Transparent)
      }
      if (this.controlsVisible) {
        Row() {
          GlassIconButton({ glyph: $r('sys.symbol.arrow_left'), label: $r('app.string.close'), onAction: this.onClose })
          Blank()
          Text((this.selected + 1).toString() + ' / ' + this.pages.length.toString())
            .padding(12).borderRadius(24).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
            .accessibilityDescription($r('app.string.pages'))
          Blank()
          Button($r('app.string.preview_image_quality')).backgroundColor(Color.Transparent).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
            .accessibilityText($r('app.string.fullscreen_switch_image_quality'))
            .bindMenu([
              { value: $r('app.string.preview_image_quality_original'), action: () => { this.quality = 'original'; this.showControls(); } },
              { value: $r('app.string.preview_image_quality_high'), action: () => { this.quality = 'high'; this.showControls(); } },
              { value: $r('app.string.preview_image_quality_medium'), action: () => { this.quality = 'medium'; this.showControls(); } }
            ], { onAppear: () => { if (this.controlsTimer !== -1) clearTimeout(this.controlsTimer); }, onDisappear: () => this.showControls() })
        }.padding(12).width('100%').layoutGravity(LocalizedAlignment.TOP)
          .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseInOut }))

      }
    }.width('100%').height('100%').backgroundColor(Color.Black)
      .onAreaChange((_old: Area, area: Area) => { this.viewportWidth = Number(area.width); })
      .onClick((event: ClickEvent) => {
        if (!this.zoomed && SettingsStore.shared.bool('fullscreenEdgeTap')) {
          if (event.x < this.viewportWidth * 0.25 && this.selected > 0) this.swiper.showPrevious();
          else if (event.x > this.viewportWidth * 0.75 && this.selected < this.pages.length - 1) this.swiper.showNext();
        }
      })
      .onTouch((event: TouchEvent) => { if (event.type === TouchType.Down) this.showControls(); })
    }
  }
}
