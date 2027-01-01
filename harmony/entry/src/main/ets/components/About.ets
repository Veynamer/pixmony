import { HdsNavDestination } from '@kit.UIDesignKit';
import { glassTitle } from './NativeStyle';

@Component
export struct About {
  build() {
    HdsNavDestination() {
      List({ space: 24 }) {
        ListItem() {
          Column({ space: 12 }) {
            Image($r('app.media.app_icon')).width(80).height(80)
            Text($r('app.string.app_name')).fontSize($r('sys.float.ohos_id_text_size_headline6')).fontWeight(FontWeight.Bold)
            Text('0.1.0').fontColor($r('sys.color.ohos_id_color_text_secondary'))
          }.width('100%').padding(24)
        }
        ListItem() { Text($r('app.string.about')).copyOption(CopyOptions.InApp) }
        ListItem() { Text($r('app.string.about_desc')).fontColor($r('sys.color.ohos_id_color_text_secondary')) }
      }.padding(24).width('100%').height('100%')
    }.titleBar(glassTitle($r('app.string.about_title')))
  }
}
