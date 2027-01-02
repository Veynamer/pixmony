import { HdsNavDestination } from '@kit.UIDesignKit';
import { LengthMetrics } from '@kit.ArkUI';
import { Novel } from '../model/Models';
import { Client } from '../services/Client';
import { glassTitle } from './NativeStyle';

@Component
export struct NovelPage {
  @Prop novel: Novel;
  @State private text: string = '';
  @State private failed: boolean = false;
  @State private busy: boolean = false;
  private generation: number = 0;
  aboutToAppear(): void { this.load(); }
  aboutToDisappear(): void { ++this.generation; }
  private async load(): Promise<void> {
    const generation = ++this.generation;
    this.busy = true; this.failed = false;
    try {
      const text = await Client.shared.novelText(this.novel.id);
      if (generation === this.generation) this.text = text;
    } catch (_) { if (generation === this.generation) this.failed = true; }
    finally { if (generation === this.generation) this.busy = false; }
  }
  build() {
    HdsNavDestination() {
      Scroll() {
        Column({ space: 16 }) {
          Text(this.novel.title).fontSize($r('sys.float.ohos_id_text_size_headline6')).fontWeight(FontWeight.Medium)
          Text(this.novel.author).fontColor($r('sys.color.ohos_id_color_text_secondary'))
          if (this.busy) { LoadingProgress().width(40).height(40) }
          else if (this.failed) {
            Text($r('app.string.request_failed'))
            Button($r('app.string.retry')).onClick(() => this.load())
          } else {
            Text(this.text).fontSize($r('sys.float.ohos_id_text_size_body1')).lineSpacing(LengthMetrics.vp(8))
              .copyOption(CopyOptions.InApp).width('100%')
          }
        }.width('100%').padding(24).alignItems(HorizontalAlign.Start)
      }.width('100%').height('100%')
    }.titleBar(glassTitle(this.novel.title))
  }
}
