import { http } from '@kit.NetworkKit';
import { image } from '@kit.ImageKit';

@Component
export struct ArtworkImage {
  @Prop @Watch('load') src: string = '';
  @Prop large: boolean = false;
  @State private pixels: image.PixelMap | undefined = undefined;
  private sequence: number = 0;
  private request?: http.HttpRequest;

  aboutToAppear(): void { this.load(); }
  aboutToDisappear(): void {
    ++this.sequence; this.request?.destroy(); this.request = undefined;
    this.pixels?.release(); this.pixels = undefined;
  }
  private async load(): Promise<void> {
    const seq = ++this.sequence;
    this.request?.destroy(); this.request = undefined;
    this.pixels?.release(); this.pixels = undefined;
    if (!this.src.startsWith('https://i.pximg.net/')) return;
    const req = http.createHttp(); this.request = req;
    try {
      const result = await req.request(this.src, {
        method: http.RequestMethod.GET, header: { 'Referer': 'https://www.pixiv.net/' },
        expectDataType: http.HttpDataType.ARRAY_BUFFER, maxLimit: 20 * 1024 * 1024,
        connectTimeout: 15000, readTimeout: 30000, maxRedirects: 0
      });
      if (result.responseCode !== 200 || seq !== this.sequence) return;
      const source = image.createImageSource(result.result as ArrayBuffer);
      try {
        const info = await source.getImageInfo();
        const limit = this.large ? 2048 : 512;
        const ratio = Math.min(1, limit / Math.max(info.size.width, info.size.height));
        const pixels = await source.createPixelMap({ desiredSize: {
          width: Math.max(1, Math.round(info.size.width * ratio)),
          height: Math.max(1, Math.round(info.size.height * ratio))
        } });
        if (seq !== this.sequence) { pixels.release(); return; }
        this.pixels = pixels;
      } finally { source.release(); }
    } catch (_) {
      // 图片加载失败时保留系统占位背景。
    } finally { if (this.request === req) { this.request = undefined; req.destroy(); } }
  }
  build() {
    Image(this.pixels ?? '').objectFit(this.large ? ImageFit.Contain : ImageFit.Cover)
      .width('100%').height('100%')
      .backgroundColor($r('sys.color.ohos_id_color_component_normal'))
  }
}
