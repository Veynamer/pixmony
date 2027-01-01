import { HdsNavDestination } from '@kit.UIDesignKit';
import { Artwork, UserProfile } from '../model/Models';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';
import { Feed } from './Feed';
import { glassTitle } from './NativeStyle';

export interface UserRoute { id: string; name: string; }

@Component
export struct UserPage {
  route: UserRoute = { id: '', name: '' };
  onOpen: (item: Artwork) => void = () => {};
  @Prop epoch: number = 0;
  @State private profile: UserProfile | undefined = undefined;
  @State private failed: boolean = false;
  private sequence: number = 0;
  aboutToAppear(): void { this.load(); }
  aboutToDisappear(): void { ++this.sequence; }
  private async load(): Promise<void> {
    const seq = ++this.sequence; this.failed = false;
    try { const profile = await Client.shared.profile(this.route.id); if (seq === this.sequence) this.profile = profile; }
    catch (_) { if (seq === this.sequence) this.failed = true; }
  }
  build() {
    HdsNavDestination() {
      Column() {
        Row({ space: 12 }) {
          if (this.profile?.avatar) {
            ArtworkImage({ src: this.profile?.avatar ?? '' }).width(64).height(64).borderRadius(32).clip(true)
          }
          Column({ space: 4 }) {
            Text(this.profile?.name ?? this.route.name).fontSize($r('sys.float.ohos_id_text_size_headline6'))
            Text('ID: ' + this.route.id).fontColor($r('sys.color.ohos_id_color_text_secondary')).copyOption(CopyOptions.InApp)
            if (this.profile) {
              Text($r('app.string.works_count', this.profile.works)).fontColor($r('sys.color.ohos_id_color_text_secondary'))
            }
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.padding(16).width('100%')
        if (this.failed) { Button($r('app.string.retry')).onClick(() => this.load()) }
        Feed({ operation: 'user', userId: this.route.id, epoch: this.epoch, bottomInset: 16, onOpen: this.onOpen }).layoutWeight(1)
      }.width('100%').height('100%')
    }.titleBar(glassTitle(this.route.name))
  }
}
