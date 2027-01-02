import { HdsNavDestination } from '@kit.UIDesignKit';
import { LengthMetrics, window } from '@kit.ArkUI';
import { Novel } from '../model/Models';
import { batteryInfo } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { SettingsStore } from '../services/SettingsStore';
import { AiClient } from '../services/AiClient';
import { Client } from '../services/Client';
import { glassTitle } from './NativeStyle';

@Component
export struct NovelPage {
  @Prop novel: Novel;
  @State private text: string = '';
  @State private failed: boolean = false;
  @State private busy: boolean = false;
  private generation: number = 0;
  private visible: boolean = false;
  private screenGeneration: number = 0;
  @State private readingProgress: number = 0;
  @State private clock: string = new Date().toLocaleTimeString();
  private clockTimer: number = -1;
  private viewportHeight: number = 1;
  private contentHeight: number = 1;
  @State private translated: string = '';
  @State private translating: boolean = false;
  private scroller: Scroller = new Scroller();
  private async screen(visible: boolean): Promise<void> {
    const seq = ++this.screenGeneration;
    try {
      const current = await window.getLastWindow(this.getUIContext().getHostContext() as common.UIAbilityContext);
      if (seq !== this.screenGeneration) return;
      await current.setWindowKeepScreenOn(visible && SettingsStore.shared.bool('readerKeepScreenOn'));
      await current.setWindowSystemBarEnable(visible && SettingsStore.shared.bool('readerImmersiveStatusBar') ? ['navigation'] : ['status', 'navigation']);
    } catch (_) {}
  }
  private paper(): ResourceColor {
    const theme = SettingsStore.shared.text('readerTheme', 'system');
    return theme === 'white' ? '#FFFBFE' : theme === 'sepia' ? '#F6EEDC' : theme === 'sage' ? '#E8EEDD' : theme === 'black' ? '#000000' : $r('sys.color.ohos_id_color_background');
  }
  private ink(): ResourceColor { return SettingsStore.shared.text('readerTheme') === 'black' ? '#E6E1E5' : SettingsStore.shared.text('readerTheme', 'system') === 'system' ? $r('sys.color.ohos_id_color_text_primary') : '#211F26'; }
  private async translateNovel(): Promise<void> {
    if (this.translating || !this.text) return; this.translating = true; const seq = this.generation;
    try {
      const text = await AiClient.shared.translate(Client.shared.userId(), 'novel:' + this.novel.id, this.novel.title, this.text);
      if (seq === this.generation) { this.translated = text; if (SettingsStore.shared.bool('translationStickToBottom')) this.scroller.scrollEdge(Edge.Bottom); }
    } catch (_) { if (seq === this.generation && this.visible) this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
    finally { if (seq === this.generation) this.translating = false; }
  }
  aboutToAppear(): void { this.load(); this.clockTimer = setInterval(() => { this.clock = new Date().toLocaleTimeString(); }, 60000); }
  aboutToDisappear(): void { ++this.generation; this.screen(false); if (this.clockTimer !== -1) clearInterval(this.clockTimer); }
  private async load(): Promise<void> {
    const generation = ++this.generation;
    this.busy = true; this.failed = false;
    try {
      const text = await Client.shared.novelText(this.novel.id);
      if (generation === this.generation) { this.text = text; Client.shared.recordHistory(undefined, this.novel).catch(() => {}); }
    } catch (_) { if (generation === this.generation) this.failed = true; }
    finally { if (generation === this.generation) this.busy = false; }
  }
  build() {
    HdsNavDestination() {
      Column() {
      if (SettingsStore.shared.bool('readerImmersiveStatusBar')) {
        Row({ space: 8 }) {
          Text(this.novel.title).fontColor(this.ink()).layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.clock).fontSize(12).fontColor(this.ink())
          Text(batteryInfo.batterySOC.toString() + '%').fontSize(12).fontColor(this.ink())
        }.width('100%').padding(12)
      }
      Scroll(this.scroller) {
        Column({ space: 16 }) {
          Text(this.novel.title).fontColor(this.ink()).fontSize($r('sys.float.ohos_id_text_size_headline6')).fontWeight(FontWeight.Medium)
          Text(this.novel.author).fontColor(this.ink()).opacity(0.6)
          if (this.busy) { LoadingProgress().width(40).height(40) }
          else if (this.failed) {
            Text($r('app.string.request_failed'))
            Button($r('app.string.retry')).onClick(() => this.load())
          } else {
            Button($r('app.string.translate_novel')).enabled(!this.translating).onClick(() => this.translateNovel())
            if (this.translating) { LoadingProgress().width(24).height(24) }
            if (this.translated) {
              Button($r('app.string.show_original_text')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => { this.translated = ''; })
            }
            ForEach((this.translated || this.text).split(/\n\s*\n/), (paragraph: string, index: number) => {
              Text(paragraph).fontSize(SettingsStore.shared.number('readerFontSize', 16))
                .lineSpacing(LengthMetrics.fp(Math.max(0, 8 + SettingsStore.shared.number('readerLineSpacing', 0))))
                .fontWeight(SettingsStore.shared.bool('readerBold') ? FontWeight.Medium : FontWeight.Normal)
                .textAlign(SettingsStore.shared.bool('readerJustified') ? TextAlign.JUSTIFY : TextAlign.Start)
                .textIndent(SettingsStore.shared.bool('readerIndent') && !/^[「『“\s]/.test(paragraph) ? SettingsStore.shared.number('readerFontSize', 16) * 2 : 0)
                .fontColor(this.ink()).copyOption(CopyOptions.InApp).width('100%')
            }, (_paragraph: string, index: number) => index.toString())
          }
        }.width('100%').padding(24).alignItems(HorizontalAlign.Start)
          .onAreaChange((_old: Area, area: Area) => { this.contentHeight = Number(area.height); })
      }.width('100%').layoutWeight(1).backgroundColor(this.paper())
        .onAreaChange((_old: Area, area: Area) => { this.viewportHeight = Number(area.height); })
        .onScroll(() => { this.readingProgress = Math.max(0, Math.min(100, this.scroller.currentOffset().yOffset / Math.max(1, this.contentHeight - this.viewportHeight) * 100)); })
      if (SettingsStore.shared.bool('readerImmersiveStatusBar')) { Text(Math.round(this.readingProgress).toString() + '%').fontSize(12).padding(8).fontColor(this.ink()) }
      }.width('100%').height('100%').backgroundColor(this.paper())
    }.titleBar(glassTitle(this.novel.title)).hideTitleBar(SettingsStore.shared.bool('readerImmersiveStatusBar'))
      .onShown(() => { this.visible = true; this.screen(true); }).onHidden(() => { this.visible = false; this.screen(false); })
  }
}
