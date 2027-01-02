import { HdsNavDestination, HdsNavigationTitleBarOptions } from '@kit.UIDesignKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { i18n } from '@kit.LocalizationKit';
import { Artwork, UserProfile, Novel, WorkSeries, CollectionRoute, RequestArgs } from '../model/Models';
import { ProfileModel, ProfileState, ProfileSection } from '../model/ProfileModel';
import { Client } from '../services/Client';
import { ArtworkImage } from './ArtworkImage';
import { ArtworkViewer } from './ArtworkViewer';
import { ProfileDetails } from './ProfileDetails';
import { ProfileText } from './ProfileText';
import { ProfileWorks } from './ProfileWorks';
import { GlassIconButton } from './GlassIconButton';
import { glassTitle } from './NativeStyle';

export interface UserRoute { id: string; name: string; }

@Component
export struct UserPage {
  route: UserRoute = { id: '', name: '' };
  onOpen: (item: Artwork) => void = () => {};
  onNovel: (novel: Novel) => void = () => {};
  onCollection: (route: CollectionRoute) => void = () => {};
  onSeries: (series: WorkSeries) => void = () => {};
  onReport: (id: string) => void = () => {};
  onLink: (url: string) => void = () => {};
  onBack: () => void = () => {};
  onChanged: () => void = () => {};
  @Prop epoch: number = 0;
  @State private profile: UserProfile | undefined = undefined;
  @State private sections: ProfileSection[] = [];
  @State private busy: boolean = false;
  @State private failed: boolean = false;
  @State private webBusy: boolean = false;
  @State private following: boolean = false;
  @State private updating: boolean = false;
  @State private blocked: boolean = false;
  @State private detailsVisible: boolean = false;
  @State private imageVisible: boolean = false;
  @State private imageUrl: string = '';
  @State private collapse: number = 0;
  @State private wide: boolean = false;
  @State private titleTop: number = 0;
  @State private contentTop: number = 0;
  private scroller: ListScroller = new ListScroller();
  private sequence: number = 0;
  private model: ProfileModel = new ProfileModel((id: string) => Client.shared.profile(id),
    (operation: string, args: RequestArgs) => Client.shared.searchFeed(operation, args),
    (profile: UserProfile, language: string) => Client.shared.webProfile(profile, language),
    (state: ProfileState) => {
      this.profile = state.profile; this.sections = state.sections; this.busy = state.busy;
      this.failed = state.failed; this.webBusy = state.webBusy;
      if (this.profile) this.following = Client.shared.followed(this.profile);
    });
  aboutToAppear(): void { this.blocked = Client.shared.blocked(this.route.id); if (!this.blocked) this.model.load(this.route.id); }
  aboutToDisappear(): void { ++this.sequence; this.model.dispose(); }
  private self(): boolean { return this.route.id === Client.shared.userId(); }
  private async follow(restrict: string = 'public'): Promise<void> {
    if (!this.profile || this.updating) return;
    const sequence = this.sequence; this.updating = true;
    try { await Client.shared.follow(this.profile, restrict); if (sequence === this.sequence && this.profile) this.following = Client.shared.followed(this.profile); }
    catch (_) { if (sequence === this.sequence) this.error(); }
    finally { if (sequence === this.sequence) this.updating = false; }
  }
  private error(): void { this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
  private async block(value: boolean): Promise<void> {
    const sequence = this.sequence;
    try {
      await Client.shared.block(this.route.id, value);
      if (sequence !== this.sequence) return;
      this.blocked = value; this.detailsVisible = false; this.onChanged();
      if (!value) this.model.load(this.route.id);
    } catch (_) { if (sequence === this.sequence) this.error(); }
  }
  private async copy(value: string): Promise<void> {
    try { await pasteboard.getSystemPasteboard().setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, value)); }
    catch (_) { this.error(); }
  }
  private details(): void {
    this.detailsVisible = true;
    const parts = i18n.System.getSystemLanguage().toLowerCase().split(/[-_]/);
    const language = parts[0] === 'zh' ? (parts.includes('hant') || parts.includes('tw') || parts.includes('hk') || parts.includes('mo') ? 'zh_tw' : 'zh') :
      ['ja', 'ko'].includes(parts[0]) ? parts[0] : 'en';
    this.model.details(language);
  }
  private image(url: string): void { if (url) { this.imageUrl = url; this.detailsVisible = false; this.imageVisible = true; } }
  private collection(operation: string, title: ResourceStr): void {
    this.onCollection({ operation: operation, args: { userId: this.route.id }, title: title });
  }
  private header(): HdsNavigationTitleBarOptions {
    const options = glassTitle('');
    options.enableComponentSafeArea = this.wide || this.blocked;
    options.content = { title: { mainTitle: '' }, menu: { value: [] }, stackBuilder: () => { this.titleControls(); } };
    return options;
  }
  @Builder
  menu() {
    Menu() {
      if (!this.following) { MenuItem({ content: $r('app.string.private_follow') }).enabled(!this.updating).onClick(() => this.follow('private')) }
      MenuItem({ content: $r('app.string.block_user') }).onClick(() => this.block(true))
      MenuItem({ content: $r('app.string.report_user') }).onClick(() => this.onReport(this.route.id))
    }
  }
  @Builder
  titleControls() {
    Row({ space: 12 }) {
      GlassIconButton({ glyph: $r('sys.symbol.arrow_left'), label: $r('app.string.go_back'), buttonSize: 40, onAction: this.onBack })
      Row({ space: 8 }) {
        if (this.profile?.avatar) {
          ArtworkImage({ src: this.profile.avatar }).width(32).height(32).borderRadius(16).clip(true)
        }
        Text(this.profile?.name ?? this.route.name).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontSize($r('sys.float.ohos_id_text_size_headline6')).layoutWeight(1)
      }.layoutWeight(1).opacity(this.wide ? 1 : this.collapse)
      if (!this.self() && !this.blocked) {
        Button({ type: ButtonType.Circle }) { SymbolGlyph($r('sys.symbol.more')).fontSize(24) }
          .width(40).height(40).backgroundColor(Color.Transparent).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
          .bindMenu(this.menu).accessibilityText($r('app.string.more_actions'))
      }
    }.width('100%').height('100%').padding({ left: 12, right: 12 })
      .onAreaChange((_old: Area, area: Area) => { this.titleTop = Number(area.globalPosition.y); })
  }
  @Builder
  followButton() {
    if (!this.self() && this.profile) {
      Button(this.following ? $r('app.string.followed') : $r('app.string.follow'), { type: ButtonType.Capsule })
        .height(44).enabled(!this.updating).onClick(() => this.follow()).opacity(this.updating ? 0.5 : 1)
        .buttonStyle(this.following ? ButtonStyleMode.NORMAL : ButtonStyleMode.EMPHASIZED)
    }
  }
  @Builder
  identity() {
    Column({ space: 12 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        ArtworkImage({ src: this.profile?.background || this.profile?.avatar || '' }).width('100%').height(this.wide ? 96 : 140)
          .linearGradientBlur(20, { fractionStops: [[0.1, 0], [0.4, 0.5], [1, 1]], direction: GradientDirection.Bottom })
          .clip(true)
        Row({ space: 12 }) {
          ArtworkImage({ src: this.profile?.avatar ?? '' }).width(this.wide ? 80 : 100).height(this.wide ? 80 : 100)
            .borderRadius(50).border({ width: 3, color: $r('sys.color.ohos_id_color_background') }).clip(true)
            .onClick(() => this.image(this.profile?.avatar ?? '')).accessibilityText(this.profile?.name ?? this.route.name)
          Blank()
          this.followButton()
        }.width('100%').alignItems(VerticalAlign.Bottom).padding({ left: 16, right: 16 })
          .margin({ top: this.wide ? 66 : 98 })
      }.width('100%')
      Column({ space: 8 }) {
        Row({ space: 8 }) {
          Text(this.profile?.name ?? this.route.name).fontSize($r('sys.float.ohos_id_text_size_headline5'))
            .fontWeight(FontWeight.Bold).copyOption(CopyOptions.InApp).layoutWeight(1)
          if (this.profile?.premium) { Text('Premium').fontColor($r('sys.color.ohos_id_color_text_primary_activated')) }
        }.width('100%')
        Row({ space: 12 }) {
          Button({ type: ButtonType.Normal }) {
            Row({ space: 4 }) {
              Text((this.profile?.following ?? 0).toString()).maxLines(1).flexShrink(0)
              Text($r('app.string.followed')).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
            }.width('100%').alignItems(VerticalAlign.Center)
          }.buttonStyle(ButtonStyleMode.TEXTUAL).layoutWeight(1).height(48).padding(0)
            .onClick(() => this.collection('userFollowing', $r('app.string.following')))
          Button({ type: ButtonType.Normal }) {
            Text('ID: ' + this.route.id).width('100%').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .textAlign(TextAlign.Start)
          }.buttonStyle(ButtonStyleMode.TEXTUAL).layoutWeight(1).height(48).padding(0).onClick(() => this.copy(this.route.id))
            .accessibilityDescription($r('app.string.copy_to_clipboard'))
        }.width('100%').alignItems(VerticalAlign.Center)
        if (this.profile?.comment) {
          ProfileText({ value: this.profile.comment, preview: true, onDetails: () => this.details() })
        }
        if (this.profile) {
          Column({ space: 2 }) {
            this.action($r('app.string.profile_more_info'), () => this.details())
            this.action($r('app.string.reading_manga_user_series'), () => this.collection('userSeries', $r('app.string.reading_manga_user_series')))
            this.action($r('app.string.community_related_users'), () => this.collection('relatedUsers', $r('app.string.community_related_users')))
          }.width('100%').borderRadius(24).clip(true)
        }
      }.width('100%').padding({ left: 16, right: 16, bottom: 16 }).alignItems(HorizontalAlign.Start)
    }.width('100%')
  }
  @Builder
  action(title: ResourceStr, action: () => void) {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 12 }) {
        Text(title).layoutWeight(1).textAlign(TextAlign.Start).fontColor($r('sys.color.ohos_id_color_text_primary'))
        SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16).fontColor([$r('sys.color.ohos_id_color_text_secondary')])
      }.width('100%').padding(20)
    }.width('100%').borderRadius(0).backgroundColor($r('sys.color.ohos_id_color_component_normal')).onClick(action)
  }
  @Builder
  detailsSheet() {
    if (this.profile) {
      ProfileDetails({ profile: this.profile, loading: this.webBusy, onCopy: (value: string) => this.copy(value),
        onLink: (url: string) => { this.detailsVisible = false; this.onLink(url); }, onImage: (url: string) => this.image(url) })
    }
  }
  @Builder
  viewer() { ArtworkViewer({ pages: [this.imageUrl], initialPage: 0, onClose: () => { this.imageVisible = false; } }) }
  @Builder
  works() {
    List({ space: 24, scroller: this.scroller }) {
      if (!this.wide) { ListItem() { this.identity() } }
      ForEach(this.sections, (section: ProfileSection) => {
        if (section.items.length > 0) {
          ListItem() {
            ProfileWorks({ section: section, epoch: this.epoch, total: this.profile?.illustrations ?? 0,
              onOpen: this.onOpen, onNovel: this.onNovel, onAll: this.onCollection, onSeries: this.onSeries }).padding({ left: 16, right: 16 })
          }
        } else if (section.failed) {
          ListItem() { Button($r('app.string.retry')).onClick(() => this.model.load(this.route.id)) }
        }
      }, (section: ProfileSection) => section.key)
      if (this.busy) { ListItem() { LoadingProgress().width(40).height(40).accessibilityText($r('app.string.loading')) } }
      if (this.failed) { ListItem() { Button($r('app.string.retry')).onClick(() => this.model.load(this.route.id)) } }
      ListItem() { Column() {}.width('100%').height(150) }
    }.width('100%').height('100%').clip(false).contentEndOffset(24).cachedCount(2)
      .onDidScroll(() => { this.collapse = Math.max(0, Math.min(1, this.scroller.currentOffset().yOffset / 140)); })
  }
  build() {
    HdsNavDestination() {
      Stack({ alignContent: Alignment.TopStart }) {
        Column() {
          Column() {
            if (this.blocked) {
              Column({ space: 16 }) {
                Text($r('app.string.user_blocked'))
                Button($r('app.string.cancel_user_blocked')).onClick(() => this.block(false))
              }.width('100%').height('100%').justifyContent(FlexAlign.Center)
            } else if (this.wide) {
              Row({ space: 24 }) {
                Scroll() { this.identity() }.width(320).height('100%')
                Column() { this.works() }.layoutWeight(1).height('100%')
              }.width('100%').height('100%')
            } else { this.works() }
          }.width('100%').layoutWeight(1).clip(false)
        }.width('100%').height('100%').padding({ top: Math.max(0, this.titleTop - this.contentTop) }).clip(false)
        if (!this.wide) {
          Column() {}.width('100%').height(Math.max(0, this.titleTop - this.contentTop))
            .backgroundColor($r('sys.color.ohos_id_color_background')).hitTestBehavior(HitTestMode.None)
        }
      }.width('100%').height('100%').clip(false)
        .onAreaChange((_old: Area, area: Area) => { this.contentTop = Number(area.globalPosition.y); })
    }.titleBar(this.header()).hideBackButton(true)
      .onShown(() => { this.blocked = Client.shared.blocked(this.route.id); if (this.profile) this.following = Client.shared.followed(this.profile); })
      .onAreaChange((_old: Area, area: Area) => { this.wide = Number(area.width) >= 840; })
      .bindSheet($$this.detailsVisible, this.detailsSheet(), { height: SheetSize.LARGE, showClose: true })
      .bindContentCover($$this.imageVisible, this.viewer)
  }
}
