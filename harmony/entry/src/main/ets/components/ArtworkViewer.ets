import { ArtworkImage } from './ArtworkImage';

@Component
struct ZoomableArtwork {
  @Prop src: string = '';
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
      ArtworkImage({ src: this.src, large: true })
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
  initialPage: number = 0;
  onClose: () => void = () => {};
  onPageChanged: (index: number) => void = () => {};
  @State private selected: number = 0;
  @State private zoomed: boolean = false;
  aboutToAppear(): void { this.selected = this.initialPage; }
  build() {
    Column() {
      Row() {
        Text((this.selected + 1).toString() + ' / ' + this.pages.length.toString())
          .fontColor(Color.White).layoutWeight(1).accessibilityText($r('app.string.pages'))
        Button($r('app.string.close')).onClick(this.onClose)
      }.padding(16).width('100%')
      Swiper() {
        ForEach(this.pages, (src: string, index: number) => {
          if (Math.abs(index - this.selected) <= 1) {
            ZoomableArtwork({ src: src, active: index === this.selected, onZoom: (value: boolean) => { this.zoomed = value; } })
          } else { Blank().width('100%').height('100%') }
        }, (src: string, index: number) => index.toString() + src)
      }.index(this.selected).loop(false).indicator(false).cachedCount(1).disableSwipe(this.zoomed)
        .onChange((index: number) => { this.selected = index; this.zoomed = false; this.onPageChanged(index); })
        .layoutWeight(1).width('100%')
      Text($r('app.string.zoom_help')).fontColor(Color.White).fontSize(12).padding(12)
    }.width('100%').height('100%').backgroundColor(Color.Black)
  }
}
