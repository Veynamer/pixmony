import { HdsNavDestination } from '@kit.UIDesignKit';
import { glassTitle } from './NativeStyle';
import { webview } from '@kit.ArkWeb';
import { WebAuth } from '../services/WebAuth';
import { Client } from '../services/Client';

@Component
export struct WebLogin {
  onComplete: () => void = () => {};
  private controller: webview.WebviewController = new webview.WebviewController();
  private auth: WebAuth = new WebAuth();
  private sequence: number = 0;
  @State private startUrl: string = '';
  @State private busy: boolean = false;
  @State private failed: boolean = false;
  @State private progress: number = 0;

  aboutToAppear(): void { this.start(); }
  aboutToDisappear(): void { ++this.sequence; this.auth.clear(); }
  private start(): void {
    ++this.sequence; this.failed = false; this.busy = false; this.progress = 0;
    try { this.startUrl = this.auth.begin(); }
    catch (_) { this.failed = true; }
  }
  private intercept(uri: string, mainFrame: boolean): boolean {
    if (uri.startsWith('pixiv:')) {
      if (mainFrame && !this.busy && !this.failed) this.finish(uri);
      return true;
    }
    // 网页不获得系统应用启动权限，登录仅允许 HTTPS 导航。
    return !uri.startsWith('https://') && uri !== 'about:blank';
  }
  private async finish(uri: string): Promise<void> {
    const seq = this.sequence;
    this.busy = true;
    try {
      const pair = this.auth.consume(uri);
      await Client.shared.loginWithCode(pair[0], pair[1]);
      if (seq === this.sequence) { this.busy = false; this.onComplete(); }
    } catch (_) {
      if (seq === this.sequence) { this.auth.clear(); this.failed = true; this.busy = false; }
    }
  }
  build() {
    HdsNavDestination() {
      Column({ space: 8 }) {
        if (this.busy) {
          LoadingProgress().width(40).height(40)
        } else if (this.failed) {
          Text($r('app.string.request_failed')).padding(16)
          Button($r('app.string.retry')).onClick(() => this.start())
        } else if (this.startUrl) {
          if (this.progress < 100) { Progress({ value: this.progress, total: 100, type: ProgressType.Linear }) }
          Web({ src: this.startUrl, controller: this.controller })
            .javaScriptAccess(true).domStorageAccess(true).fileAccess(false)
            .mixedMode(MixedMode.None).multiWindowAccess(false)
            .onLoadIntercept((event) => {
              return event ? this.intercept(event.data.getRequestUrl(), event.data.isMainFrame()) : true;
            })
            .onOverrideUrlLoading((request) => this.intercept(request.getRequestUrl(), request.isMainFrame()))
            .onProgressChange((event) => { if (event) this.progress = event.newProgress; })
            .onErrorReceive((event) => {
              if (event?.request.isMainFrame() && !event.request.getRequestUrl().startsWith('pixiv:') && !this.busy) {
                this.failed = true;
              }
            })
            .onSslErrorEventReceive((event) => { event?.handler.handleCancel(); this.failed = true; })
            .layoutWeight(1).width('100%')
        }
      }.width('100%').height('100%')
    }.titleBar(glassTitle($r('app.string.sign_in'))).hideBackButton(this.busy)
      .onBackPressed(() => {
        if (this.busy) return true;
        if (!this.failed && this.startUrl && this.controller.accessBackward()) {
          this.controller.backward(); return true;
        }
        return false;
      })
  }
}
