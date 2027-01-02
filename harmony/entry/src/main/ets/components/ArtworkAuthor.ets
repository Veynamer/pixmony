import { Artwork, UserProfile } from '../model/Models';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';

@Component
export struct ArtworkAuthor {
  @Prop artwork: Artwork;
  @Prop works: Artwork[] = [];
  @Prop contentWidth: number = 360;
  @Prop compact: boolean = false;
  @Prop @Watch('sync') epoch: number = 0;
  onAuthor: (id: string, name: string) => void = () => {};
  onOpen: (item: Artwork) => void = () => {};
  @State private followed: boolean = false;
  @State private busy: boolean = false;
  private generation: number = 0;
  aboutToAppear(): void { this.sync(); }
  aboutToDisappear(): void { ++this.generation; }
  private profile(): UserProfile {
    return { id: this.artwork.userId, name: this.artwork.author, avatar: this.artwork.avatar, comment: '',
      works: 0, following: 0, premium: false, followed: this.artwork.followed ?? false };
  }
  private sync(): void { this.followed = Client.shared.followed(this.profile()); }
  private async follow(restrict: string = 'public'): Promise<void> {
    if (this.busy) return; const generation = this.generation; this.busy = true;
    try { await Client.shared.follow(this.profile(), restrict); if (generation === this.generation) this.sync(); }
    catch (_) { if (generation === this.generation) this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
    finally { if (generation === this.generation) this.busy = false; }
  }
  @Builder
  identity() {
    Row({ space: 12 }) {
      ArtworkImage({ src: this.artwork.avatar }).width(48).height(48).borderRadius(24).clip(true)
      Column({ space: 4 }) {
        Text(this.artwork.author).fontWeight(FontWeight.Medium).maxLines(2).width('100%')
        Text('ID: ' + this.artwork.userId).fontSize($r('sys.float.ohos_id_text_size_body2'))
          .fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%').copyOption(CopyOptions.InApp)
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%').onClick(() => this.onAuthor(this.artwork.userId, this.artwork.author)).focusable(true).accessibilityGroup(true)
  }
  @Builder
  followMenu() {
    Menu() {
      MenuItem({ content: $r('app.string.private_follow') }).enabled(!this.followed).onClick(() => { this.follow('private'); })
    }
  }
  @Builder
  followButton() {
    Button(this.followed ? $r('app.string.followed') : $r('app.string.follow'))
      .buttonStyle(this.followed ? ButtonStyleMode.NORMAL : ButtonStyleMode.EMPHASIZED).enabled(!this.busy)
      .onClick(() => {
        if (!this.followed) this.follow();
        else this.getUIContext().showAlertDialog({ title: $r('app.string.followed'), message: this.artwork.author,
          primaryButton: { value: $r('app.string.cancel'), action: () => {} },
          secondaryButton: { value: $r('app.string.unfollow'), action: () => { this.follow(); } } });
      })
      .bindContextMenu(this.followMenu, ResponseType.LongPress)
  }
  build() {
    Column({ space: 2 }) {
      if (this.compact || this.contentWidth < 340) {
        Column({ space: 12 }) { this.identity(); this.followButton() }.width('100%').padding(16)
          .backgroundColor($r('sys.color.ohos_id_color_component_normal'))
      } else {
        Row({ space: 12 }) {
          Column() { this.identity() }.layoutWeight(1)
          this.followButton()
        }.width('100%').padding(16).backgroundColor($r('sys.color.ohos_id_color_component_normal'))
      }
      if (!this.compact && this.works.length) {
        Row({ space: 0 }) {
          ForEach(this.works.slice(0, Math.max(2, Math.floor(this.contentWidth / 100))), (item: Artwork) => {
            ArtworkImage({ src: item.preview }).layoutWeight(1).aspectRatio(1).onClick(() => this.onOpen(item)).accessibilityText(item.title)
          }, (item: Artwork) => item.id)
        }.width('100%')
      }
    }.width('100%').borderRadius(20).clip(true)
  }
}
