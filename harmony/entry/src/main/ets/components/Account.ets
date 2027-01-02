import { UserProfile } from '../model/Models';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';
import { SettingsRow } from './SettingsRow';

@Component
export struct Account {
  scroller: ListScroller = new ListScroller();
  @Prop topInset: number = 16;
  onChanged: () => void = () => {};
  onWebLogin: () => void = () => {};
  onProfile: (id: string, name: string) => void = () => {};
  onBookmarks: () => void = () => {};
  onFollowing: () => void = () => {};
  onFollowList: () => void = () => {};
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
  @Styles
  card() {
    .margin({ left: 16, right: 16 }).borderRadius(20).clip(true)
  }
  @Styles
  cardItem() {
    .height(undefined).padding(0)
  }
  @Builder
  identity() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 12 }) {
        Stack() {
          if (this.profile?.avatar) {
            ArtworkImage({ src: this.profile?.avatar ?? '' }).width(56).height(56)
          } else {
            SymbolGlyph($r('sys.symbol.person_fill')).fontSize(28)
              .fontColor([$r('sys.color.ohos_id_color_text_secondary')])
          }
        }.width(56).height(56).borderRadius(28).clip(true)
          .backgroundColor($r('sys.color.ohos_id_color_component_normal')).accessibilityLevel('no')
        Column({ space: 4 }) {
          Text(this.connected ? (this.profile?.name || Client.shared.name() || $r('app.string.account')) : $r('app.string.sign_in'))
            .fontSize($r('sys.float.ohos_id_text_size_headline8')).fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.ohos_id_color_text_primary')).width('100%')
          if (this.connected && (this.profile?.id || Client.shared.userId())) {
            Text('ID: ' + (this.profile?.id ?? Client.shared.userId()))
              .fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%')
          }
          if (!this.connected) {
            Text($r('app.string.account_help')).fontSize($r('sys.float.ohos_id_text_size_body2'))
              .fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%')
          }
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        if (this.loading) { LoadingProgress().width(20).height(20).accessibilityText($r('app.string.loading')) }
        else {
          SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16)
            .fontColor([$r('sys.color.ohos_id_color_text_tertiary')]).accessibilityLevel('no')
        }
      }.width('100%')
    }.buttonStyle(ButtonStyleMode.TEXTUAL).backgroundColor(Color.Transparent).borderRadius(12).enabled(!this.busy)
      .width('100%').padding(12).constraintSize({ minHeight: 80 })
      .accessibilityDescription(this.connected ? $r('app.string.view_profile') : $r('app.string.sign_in'))
      .onClick(() => { if (this.connected) this.openProfile(); else this.onWebLogin(); })
  }
  @Builder
  statistic(value: number, title: Resource, action: () => void) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 4 }) {
        Text(value.toString()).fontSize($r('sys.float.ohos_id_text_size_body1')).fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.ohos_id_color_text_primary')).width('100%').textAlign(TextAlign.Center)
        Text(title).fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
          .width('100%').textAlign(TextAlign.Center)
      }.width('100%')
    }.buttonStyle(ButtonStyleMode.TEXTUAL).backgroundColor(Color.Transparent).borderRadius(12).padding(12)
      .layoutWeight(1).constraintSize({ minHeight: 64 }).enabled(!this.busy).onClick(action)
  }
  build() {
    List({ space: 12, scroller: this.scroller }) {
      ListItemGroup({ style: ListItemGroupStyle.CARD }) {
        ListItem({ style: ListItemStyle.CARD }) { this.identity() }.cardItem()
        if (this.profile) {
          ListItem({ style: ListItemStyle.CARD }) {
            Row() {
              this.statistic(this.profile.works, $r('app.string.works'), () => this.openProfile())
              this.statistic(this.profile.following, $r('app.string.following'), this.onFollowList)
            }.width('100%').alignItems(VerticalAlign.Top)
          }.cardItem()
        }
      }.card().divider({ strokeWidth: 0.5, startMargin: 12, endMargin: 12, color: $r('sys.color.ohos_id_color_list_separator') })
      if (this.connected) {
        ListItemGroup({ style: ListItemGroupStyle.CARD }) {
          ListItem({ style: ListItemStyle.CARD }) {
            SettingsRow({ title: $r('app.string.bookmarks'), icon: 'bookmarks', arrow: true, onActivate: this.onBookmarks })
          }.cardItem()
          ListItem({ style: ListItemStyle.CARD }) {
            SettingsRow({ title: $r('app.string.following_feed'), icon: 'following', arrow: true, onActivate: this.onFollowing })
          }.cardItem()
          ListItem({ style: ListItemStyle.CARD }) {
            SettingsRow({ title: $r('app.string.my_works'), icon: 'works', arrow: true, onActivate: () => this.openProfile() })
          }.cardItem()
        }.card().divider({ strokeWidth: 0.5, startMargin: 56, endMargin: 12, color: $r('sys.color.ohos_id_color_list_separator') })
      }
      ListItemGroup({ style: ListItemGroupStyle.CARD }) {
        ListItem({ style: ListItemStyle.CARD }) {
          SettingsRow({ title: $r('app.string.setting'), icon: 'settings', arrow: true, onActivate: this.onSettings })
        }.cardItem()
        ListItem({ style: ListItemStyle.CARD }) {
          SettingsRow({ title: $r('app.string.about_title'), icon: 'about', arrow: true, onActivate: this.onAbout })
        }.cardItem()
      }.card().divider({ strokeWidth: 0.5, startMargin: 56, endMargin: 12, color: $r('sys.color.ohos_id_color_list_separator') })
      if (this.connected) {
        ListItemGroup({ style: ListItemGroupStyle.CARD }) {
          ListItem({ style: ListItemStyle.CARD }) {
            SettingsRow({ title: $r('app.string.sign_out'), destructive: true, busy: this.busy, onActivate: () => this.confirmLogout() })
          }.cardItem()
        }.card()
      }
      if (this.failed) {
        ListItemGroup({ style: ListItemGroupStyle.CARD }) {
          ListItem({ style: ListItemStyle.CARD }) {
            Text($r('app.string.request_failed')).fontSize($r('sys.float.ohos_id_text_size_body2'))
              .fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%').padding(12)
          }.cardItem()
          ListItem({ style: ListItemStyle.CARD }) {
            SettingsRow({ title: $r('app.string.retry'), busy: this.loading || this.busy,
              onActivate: () => { if (this.failedLogout) this.confirmLogout(); else this.load(); } })
          }.cardItem()
        }.card()
      }
    }.width('100%').height('100%').cachedCount(2).contentStartOffset(this.topInset).contentEndOffset(96).clip(false)
      .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }
}
