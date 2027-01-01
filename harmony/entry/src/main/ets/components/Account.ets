import { Client } from '../services/Client';
@Component
export struct Account {
  onChanged: () => void = () => {};
  onWebLogin: () => void = () => {};
  @Prop @Watch('sync') epoch: number = 0;
  private sync(): void { this.connected = Client.shared.signedIn(); }
  @State private connected: boolean = Client.shared.signedIn();
  @State private busy: boolean = false;
  @State private failed: boolean = false;
  private async logout(): Promise<void> {
    this.busy = true; this.failed = false;
    try { await Client.shared.logout(); this.connected = false; this.onChanged(); }
    catch (_) { this.failed = true; this.connected = Client.shared.signedIn(); this.onChanged(); }
    finally { this.busy = false; }
  }
  build() {
    List({ space: 16 }) {
      ListItem() {
        Column({ space: 16 }) {
          if (this.connected) {
            Text($r('app.string.connected')).fontSize($r('sys.float.ohos_id_text_size_headline6'))
            Text(Client.shared.name()).fontColor($r('sys.color.ohos_id_color_text_secondary'))
            Button($r('app.string.sign_out')).enabled(!this.busy).onClick(() => this.logout())
          } else {
            Text($r('app.string.sign_in')).fontSize($r('sys.float.ohos_id_text_size_headline6'))
            Text($r('app.string.account_help')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
            Button($r('app.string.connect')).enabled(!this.busy).onClick(() => this.onWebLogin())
          }
          if (this.busy) { LoadingProgress().width(32).height(32) }
          if (this.failed) { Text($r('app.string.request_failed')).fontColor($r('sys.color.ohos_id_color_text_secondary')) }
        }.width('100%').alignItems(HorizontalAlign.Start)
      }
      ListItem() { Text($r('app.string.about')).fontColor($r('sys.color.ohos_id_color_text_secondary')) }
    }.width('100%').height('100%').padding({ top: 16, left: 16, right: 16, bottom: 96 })
  }
}
