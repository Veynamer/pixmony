import { http } from '@kit.NetworkKit';
import { image } from '@kit.ImageKit';
import { SettingsStore } from '../services/SettingsStore';
import { OriginalFile } from '../services/OriginalFile';

@Component
export struct ArtworkImage {
  @Prop @Watch('load') src: string = '';
  @Prop large: boolean = false;
  onSize: (width: number, height: number) => void = () => {};
  @Prop @Watch('load') original: boolean = false;
  @State private localImage: string = '';
  @State private pixels: image.PixelMap | undefined = undefined;
  @State private loading: boolean = false;
  @State private failed: boolean = false;
  private sequence: number = 0;
  private request?: http.HttpRequest;
  private originalFile: OriginalFile = new OriginalFile();

  aboutToAppear(): void { this.load(); }
  aboutToDisappear(): void {
    ++this.sequence; this.request?.destroy(); this.request = undefined;
    this.originalFile.cancel(); OriginalFile.remove(this.localImage); this.localImage = '';
    this.pixels?.release(); this.pixels = undefined;
  }
  private async load(): Promise<void> {
    const seq = ++this.sequence;
    this.request?.destroy(); this.request = undefined;
    this.originalFile.cancel(); OriginalFile.remove(this.localImage); this.localImage = '';
    this.pixels?.release(); this.pixels = undefined;
    this.failed = false; this.loading = false;
    if (!this.src.startsWith('https://i.pximg.net/') && !this.src.startsWith('https://s.pximg.net/')) return;
    this.loading = true;
    if (this.original) {
      let downloaded = '';
      try {
        const context = this.getUIContext().getHostContext();
        if (!context) throw new Error('NO_CONTEXT');
        const path = await this.originalFile.fetch(context.cacheDir, this.src); downloaded = path;
        if (seq !== this.sequence) { OriginalFile.remove(path); return; }
        const source = image.createImageSource(path);
        try { const info = await source.getImageInfo(); if (seq === this.sequence) this.onSize(info.size.width, info.size.height); }
        finally { source.release(); }
        if (seq !== this.sequence) { OriginalFile.remove(path); return; }
        this.localImage = path; downloaded = '';
      } catch (_) { if (seq === this.sequence) this.failed = true; }
      finally { OriginalFile.remove(downloaded); if (seq === this.sequence) this.loading = false; }
      return;
    }
    const req = http.createHttp(); this.request = req;
    try {
      const result = await req.request(this.src.replace('https://i.pximg.net/', 'https://' + SettingsStore.shared.text('imageHost', 'i.pximg.net') + '/'), {
        method: http.RequestMethod.GET, header: { 'Referer': 'https://www.pixiv.net/' },
        expectDataType: http.HttpDataType.ARRAY_BUFFER, maxLimit: 20 * 1024 * 1024,
        usingProxy: SettingsStore.shared.proxy(), dnsOverHttps: SettingsStore.shared.text('dnsOverHttps') || undefined, connectTimeout: 15000, readTimeout: 30000, maxRedirects: 0
      });
      if (seq !== this.sequence) return;
      if (result.responseCode !== 200) { this.failed = true; return; }
      const source = image.createImageSource(result.result as ArrayBuffer);
      try {
        const info = await source.getImageInfo();
        if (seq === this.sequence) this.onSize(info.size.width, info.size.height);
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
      if (seq === this.sequence) this.failed = true;
    } finally {
      if (seq === this.sequence) this.loading = false;
      if (this.request === req) { this.request = undefined; req.destroy(); }
    }
  }
  build() {
    Stack() {
      if (this.original) {
        Image(this.localImage ? 'file://' + this.localImage : '').objectFit(ImageFit.Contain).autoResize(false)
          .interpolation(ImageInterpolation.High)
          .width('100%').height('100%').onError(() => { if (this.localImage) this.failed = true; })
      } else {
        Image(this.pixels ?? '').objectFit(this.large ? ImageFit.Contain : ImageFit.Cover).width('100%').height('100%')
      }
      if (this.loading && this.large) { LoadingProgress().width(32).height(32).accessibilityText($r('app.string.loading')) }
      if (this.failed) { Button($r('app.string.retry')).onClick(() => this.load()) }
    }.width('100%').height('100%').backgroundColor($r('sys.color.ohos_id_color_component_normal'))
  }
}
