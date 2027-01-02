import { UserProfile, ProfileField } from '../model/Models';
import { ArtworkImage } from './ArtworkImage';
import { ProfileText, profileLink } from './ProfileText';

function fieldLabel(key: string): ResourceStr {
  if (key === 'account') return $r('app.string.profile_account');
  if (key === 'webpage') return $r('app.string.profile_webpage');
  if (key === 'twitter_url') return $r('app.string.profile_twitter_url');
  if (key === 'pawoo_url') return $r('app.string.profile_pawoo');
  if (key === 'twitter_account') return $r('app.string.profile_twitter');
  if (key === 'gender') return $r('app.string.profile_gender');
  if (key === 'age') return $r('app.string.profile_age');
  if (key === 'birthday') return $r('app.string.profile_birthday');
  if (key === 'region') return $r('app.string.profile_region');
  if (key === 'job') return $r('app.string.profile_job');
  if (key === 'pc') return $r('app.string.profile_pc');
  if (key === 'monitor') return $r('app.string.profile_monitor');
  if (key === 'tool') return $r('app.string.profile_tool');
  if (key === 'scanner') return $r('app.string.profile_scanner');
  if (key === 'tablet') return $r('app.string.profile_tablet');
  if (key === 'mouse') return $r('app.string.profile_mouse');
  if (key === 'printer') return $r('app.string.profile_printer');
  if (key === 'desktop') return $r('app.string.profile_desktop');
  if (key === 'music') return $r('app.string.profile_music');
  if (key === 'desk') return $r('app.string.profile_desk');
  if (key === 'chair') return $r('app.string.profile_chair');
  if (key === 'comment') return $r('app.string.profile_workspace_comment');
  return key;
}

@Component
struct ProfileFieldRow {
  @Prop field: ProfileField;
  onCopy: (value: string) => void = () => {};
  onLink: (value: string) => void = () => {};
  @State private expanded: boolean = false;
  build() {
    Row({ space: 12 }) {
      Column({ space: 6 }) {
        Text(fieldLabel(this.field.key)).fontSize($r('sys.float.ohos_id_text_size_body2'))
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        Text(this.field.value).width('100%').maxLines(this.field.action || this.expanded ? 2147483647 : 3)
          .textOverflow({ overflow: TextOverflow.Ellipsis }).copyOption(CopyOptions.InApp)
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      if (this.field.action === 'copy') { SymbolGlyph($r('sys.symbol.doc_text_on_doc_text')).fontSize(20) }
      else if (this.field.action === 'link' && profileLink(this.field.value)) { SymbolGlyph($r('sys.symbol.arrow_up_right')).fontSize(20) }
      else { SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(16).rotate({ angle: this.expanded ? 180 : 0 }) }
    }.width('100%').padding(16).borderRadius(16).backgroundColor($r('sys.color.ohos_id_color_component_normal'))
      .onClick(() => {
        if (this.field.action === 'copy') this.onCopy(this.field.value);
        else if (this.field.action === 'link') { if (profileLink(this.field.value)) this.onLink(this.field.value); }
        else this.getUIContext().animateTo({ duration: 220 }, () => { this.expanded = !this.expanded; });
      }).focusable(true).accessibilityGroup(true)
  }
}

@Component
export struct ProfileDetails {
  @Prop profile: UserProfile;
  @Prop loading: boolean = false;
  onCopy: (value: string) => void = () => {};
  onLink: (value: string) => void = () => {};
  onImage: (value: string) => void = () => {};
  build() {
    Scroll() {
      Column({ space: 16 }) {
        Row() {
          Text($r('app.string.profile_more_info')).layoutWeight(1).fontSize($r('sys.float.ohos_id_text_size_headline6'))
          if (this.loading) { LoadingProgress().width(24).height(24) }
        }.width('100%')
        if (this.profile.comment) {
          Text($r('app.string.profile_introduction')).fontWeight(FontWeight.Medium)
          ProfileText({ value: this.profile.comment, onLink: this.onLink })
        }
        Text($r('app.string.profile_details')).fontWeight(FontWeight.Medium)
        ProfileFieldRow({ field: { key: 'ID', value: this.profile.id, action: 'copy' }, onCopy: this.onCopy })
        ForEach(this.profile.fields ?? [], (field: ProfileField) => {
          ProfileFieldRow({ field: field, onCopy: this.onCopy, onLink: this.onLink })
        }, (field: ProfileField) => field.key)
        if (this.profile.workspaceImage || (this.profile.workspace?.length ?? 0) > 0) {
          Text($r('app.string.profile_workspace')).fontWeight(FontWeight.Medium)
          if (this.profile.workspaceImage) {
            ArtworkImage({ src: this.profile.workspaceImage, large: true }).width('100%').height(240).borderRadius(20).clip(true)
              .onClick(() => this.onImage(this.profile.workspaceImage ?? ''))
          }
          ForEach(this.profile.workspace ?? [], (field: ProfileField) => { ProfileFieldRow({ field: field }) }, (field: ProfileField) => field.key)
        }
      }.width('100%').padding(20).alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%').scrollBar(BarState.Auto)
  }
}
