import { UserProfile } from '../model/Models';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';

@Component
export struct Account {
  scroller: ListScroller = new ListScroller();
  @Prop topInset: number = 16;
  onChanged: () => void = () => {};
  onWebLogin: () => void = () => {};
  onProfile: (id: string, name: string) => void = () => {};
  onBookmarks: () => void = () => {};
  onFollowing: () => void = () => {};
  onSettings: () => void = () => {};
  onAbout: () => void = () => {};
  @Prop @Watch('sync') epoch: number = 0;
  @Prop @Watch('load') active: boolean = false;
  @State private connected: boolean = Client.shared.signedIn();
  @State private profile: UserProfile | undefined = undefined;
  @State private busy: boolean = false;
  @State private loading: boolean = false;
  @State private failed: boolean = false;
  @State private failedLogout: boolean = false;
  private sequence: number = 0;

  aboutToAppear(): void { this.load(); }
  aboutToDisappear(): void { ++this.sequence; this.loading = false; }
  private sync(): void {
    ++this.sequence; this.profile = undefined; this.loading = false; this.failed = false;
    this.connected = Client.shared.signedIn(); this.load();
  }
  private async load(): Promise<void> {
    if (!this.active || !this.connected || this.profile || this.loading || this.busy) return;
    const seq = ++this.sequence;
    this.loading = true; this.failed = false; this.failedLogout = false;
    try {
      const profile = await Client.shared.profile();
      if (seq === this.sequence) this.profile = profile;
    } catch (_) { if (seq === this.sequence) this.failed = true; }
    finally { if (seq === this.sequence) this.loading = false; }
  }
  private openProfile(): void {
    const id = this.profile?.id ?? Client.shared.userId();
    if (id) this.onProfile(id, this.profile?.name ?? Client.shared.name());
  }
  private confirmLogout(): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.sign_out'), message: $r('app.string.sign_out_confirm'),
      primaryButton: { value: $r('app.string.cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.sign_out'), action: () => this.logout() }
    });
  }
  private async logout(): Promise<void> {
    ++this.sequence; this.loading = false; this.busy = true; this.failed = false;
    try { await Client.shared.logout(); this.connected = false; this.profile = undefined; this.onChanged(); }
    catch (_) { this.failed = true; this.failedLogout = true; this.connected = Client.shared.signedIn(); }
    finally { this.busy = false; }
  }
  @Builder
  entry(icon: Resource, title: ResourceStr, action: () => void) {
    Row({ space: 16 }) {
      SymbolGlyph(icon).fontSize(24).fontColor([$r('sys.color.ohos_id_color_text_secondary')])
      Text(title).layoutWeight(1).fontSize($r('sys.float.ohos_id_text_size_body1'))
      SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16)
        .fontColor([$r('sys.color.ohos_id_color_text_secondary')])
    }.padding(20).width('100%').onClick(action).focusable(true).accessibilityGroup(true)
  }
  build() {
    List({ space: 24, scroller: this.scroller }) {
      ListItemGroup({ style: ListItemGroupStyle.CARD }) {
        ListItem() {
          Row({ space: 16 }) {
            if (this.profile?.avatar) {
              ArtworkImage({ src: this.profile?.avatar ?? '' }).width(64).height(64).borderRadius(32).clip(true)
            } else {
              SymbolGlyph($r('sys.symbol.person')).fontSize(64)
                .fontColor([$r('sys.color.ohos_id_color_text_secondary')])
            }
            Column({ space: 6 }) {
              Text(this.connected ? (this.profile?.name || Client.shared.name() || $r('app.string.account')) : $r('app.string.sign_in'))
                .fontSize($r('sys.float.ohos_id_text_size_headline6')).fontWeight(FontWeight.Bold).maxLines(2)
              if (this.connected && (this.profile?.id || Client.shared.userId())) {
                Text('ID: ' + (this.profile?.id ?? Client.shared.userId()))
                  .fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
              }
              Text(this.connected ? $r('app.string.view_profile') : $r('app.string.account_help'))
                .fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            if (this.loading) { LoadingProgress().width(24).height(24) }
          }.padding(20).width('100%').onClick(() => { if (this.connected) this.openProfile(); else this.onWebLogin(); })
            .accessibilityGroup(true).focusable(true)
        }
        if (this.profile) {
          ListItem() {
            Row() {
              Column({ space: 4 }) {
                Text(this.profile.works.toString()).fontWeight(FontWeight.Bold)
                Text($r('app.string.works')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
              }.layoutWeight(1).padding(16).onClick(() => this.openProfile()).focusable(true).accessibilityGroup(true)
              Column({ space: 4 }) {
                Text(this.profile.following.toString()).fontWeight(FontWeight.Bold)
                Text($r('app.string.following')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
              }.layoutWeight(1).padding(16).accessibilityGroup(true)
            }.width('100%')
          }
        }
      }
      if (this.connected) {
        ListItemGroup({ style: ListItemGroupStyle.CARD }) {
          ListItem() { this.entry($r('sys.symbol.bookmark'), $r('app.string.bookmarks'), this.onBookmarks) }
          ListItem() { this.entry($r('sys.symbol.person'), $r('app.string.following_feed'), this.onFollowing) }
          ListItem() { this.entry($r('sys.symbol.house'), $r('app.string.my_works'), () => this.openProfile()) }
        }.divider({ strokeWidth: 0.5, startMargin: 60, endMargin: 16, color: $r('sys.color.ohos_id_color_component_normal') })
      } else {
        ListItem() { Button($r('app.string.connect')).onClick(() => this.onWebLogin()).width('100%') }
      }
      ListItemGroup({ style: ListItemGroupStyle.CARD }) {
        ListItem() { this.entry($r('sys.symbol.gearshape'), $r('app.string.setting'), this.onSettings) }
        ListItem() { this.entry($r('sys.symbol.info_circle'), $r('app.string.about_title'), this.onAbout) }
        if (this.connected) {
          ListItem() { Button($r('app.string.sign_out')).enabled(!this.busy).onClick(() => this.confirmLogout()).margin(16) }
        }
      }
      if (this.busy) { ListItem() { LoadingProgress().width(32).height(32) } }
      if (this.failed) {
        ListItem() {
          Column({ space: 8 }) {
            Text($r('app.string.request_failed')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
            Button($r('app.string.retry')).onClick(() => { if (this.failedLogout) this.confirmLogout(); else this.load(); })
          }.width('100%')
        }
      }
    }.width('100%').height('100%').contentStartOffset(this.topInset).contentEndOffset(96).padding({ left: 16, right: 16 }).clip(false)
  }
}
