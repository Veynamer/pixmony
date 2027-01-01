import { Client } from '../services/Client';
@Component
export struct Account {
  onChanged: () => void = () => {};
  @State private token: string = '';
  @State private connected: boolean = Client.shared.signedIn();
  @State private busy: boolean = false;
  @State private failed: boolean = false;
  private async submit(): Promise<void> {
    this.busy = true; this.failed = false;
    try {
      await Client.shared.login(this.token); this.token = '';
      this.connected = true; this.onChanged();
    } catch (_) { this.failed = true; }
    finally { this.busy = false; }
  }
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
            TextInput({ placeholder: $r('app.string.token_hint'), text: this.token })
              .type(InputType.Password).maxLength(1000).enabled(!this.busy)
              .onChange((value: string) => { this.token = value; })
              .accessibilityText($r('app.string.token_hint'))
            Button($r('app.string.connect')).enabled(!this.busy && this.token.trim().length > 0)
              .onClick(() => this.submit())
          }
          if (this.busy) { LoadingProgress().width(32).height(32) }
          if (this.failed) { Text($r('app.string.request_failed')).fontColor($r('sys.color.ohos_id_color_text_secondary')) }
        }.width('100%').alignItems(HorizontalAlign.Start)
      }
      ListItem() { Text($r('app.string.about')).fontColor($r('sys.color.ohos_id_color_text_secondary')) }
    }.width('100%').height('100%').padding(16)
  }
}
