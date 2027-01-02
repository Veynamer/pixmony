import { HdsNavDestination } from '@kit.UIDesignKit';
import { ReportTopic } from '../model/Models';
import { Client } from '../services/Client';
import { glassTitle } from './NativeStyle';

@Component
export struct UserReportPage {
  userId: string = '';
  commentId: string = '';
  onComplete: () => void = () => {};
  @State private topics: ReportTopic[] = [];
  @State private topic: number = -1;
  @State private description: string = '';
  @State private busy: boolean = false;
  @State private loading: boolean = false;
  @State private failed: boolean = false;
  private sequence: number = 0;
  aboutToAppear(): void { this.load(); }
  aboutToDisappear(): void { ++this.sequence; }
  private async load(): Promise<void> {
    const sequence = ++this.sequence; this.loading = true; this.failed = false;
    try { const topics = await (this.commentId ? Client.shared.commentReportTopics() : Client.shared.reportTopics()); if (sequence === this.sequence) this.topics = topics; }
    catch (_) { if (sequence === this.sequence) this.failed = true; }
    finally { if (sequence === this.sequence) this.loading = false; }
  }
  private async submit(): Promise<void> {
    if (this.busy || this.topic < 0 || !this.description.trim()) return;
    const sequence = this.sequence; this.busy = true; this.failed = false;
    try {
      if (this.commentId) await Client.shared.reportComment(this.commentId, this.topic, this.description.trim());
      else await Client.shared.reportUser(this.userId, this.topic, this.description.trim());
      if (sequence === this.sequence) {
        this.getUIContext().getPromptAction().showToast({ message: $r('app.string.report_success') }); this.onComplete();
      }
    } catch (_) { if (sequence === this.sequence) this.failed = true; }
    finally { if (sequence === this.sequence) this.busy = false; }
  }
  build() {
    HdsNavDestination() {
      Column({ space: 16 }) {
        if (this.loading) { LoadingProgress().width(40).height(40) }
        if (this.topics.length > 0) {
          Text($r('app.string.report_reason'))
          Select(this.topics.map((topic: ReportTopic): SelectOption => { return { value: topic.title }; }))
            .value($r('app.string.select_report_reason')).enabled(!this.busy)
            .onSelect((index: number) => { this.topic = this.topics[index].id; })
          Text($r('app.string.report_detail'))
          TextArea({ text: this.description, placeholder: $r('app.string.report_detail_hint') }).maxLength(3000).layoutWeight(1)
            .enabled(!this.busy).onChange((value: string) => { this.description = value; })
          Button($r('app.string.send')).width('100%').enabled(!this.busy && this.topic >= 0 && !!this.description.trim())
            .onClick(() => this.submit())
        }
        if (this.failed) {
          Text($r('app.string.request_failed'))
          if (this.topics.length === 0) { Button($r('app.string.retry')).onClick(() => this.load()) }
        }
      }.width('100%').height('100%').padding(20).alignItems(HorizontalAlign.Start)
    }.titleBar(glassTitle(this.commentId ? $r('app.string.report_comment') : $r('app.string.report_user')))
  }
}
