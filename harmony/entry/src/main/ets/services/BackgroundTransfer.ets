import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { common, wantAgent } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';

// 串行切换持续任务，防止下载完成早于通知创建时遗留后台任务。
export class BackgroundTransfer {
  private desired: boolean = false;
  private active: boolean = false;
  private failed: boolean = false;
  private flight?: Promise<void>;
  private context?: common.UIAbilityContext;
  private notificationId: number = -1;
  private lastTime: number = 0;
  private lastProgress: number = -1;
  private title: string = 'Pixmony';
  private fileName: string = '';
  private progress: number = 0;
  init(context: common.UIAbilityContext): void { this.context = context; }
  setActive(active: boolean): void {
    if (this.desired !== active) this.failed = false;
    this.desired = active;
    if (this.failed) return;
    if (!this.flight) {
      this.flight = this.sync().catch(() => { this.failed = true; }).finally(() => {
        this.flight = undefined; if (!this.failed && this.active !== this.desired) this.setActive(this.desired);
      });
    }
  }
  private async sync(): Promise<void> {
    if (!this.context) return;
    while (this.active !== this.desired) {
      if (this.desired) {
        const agent = await wantAgent.getWantAgent({ wants: [{ bundleName: this.context.abilityInfo.bundleName,
          abilityName: this.context.abilityInfo.name, parameters: { pixmonyDownloads: true } }],
          actionType: wantAgent.OperationType.START_ABILITY, requestCode: 42,
          actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG] });
        const notification = await backgroundTaskManager.startBackgroundRunning(this.context, ['dataTransfer'], agent);
        this.notificationId = notification.notificationId; this.active = true; this.lastProgress = -1; this.publish();
      } else {
        await backgroundTaskManager.stopBackgroundRunning(this.context); this.active = false; this.notificationId = -1;
      }
    }
  }
  update(title: string, fileName: string, progress: number): void {
    this.title = title; this.fileName = fileName; this.progress = Math.max(0, Math.min(100, Math.round(progress * 100)));
    this.publish();
  }
  private publish(): void {
    if (!this.active || this.notificationId < 0) return;
    const now = Date.now();
    if (this.lastProgress >= 0 && this.progress < 100 && (now - this.lastTime < 1000 || Math.abs(this.progress - this.lastProgress) < 2)) return;
    this.lastTime = now; this.lastProgress = this.progress;
    const request: notificationManager.NotificationRequest = {
      id: this.notificationId, notificationSlotType: notificationManager.SlotType.LIVE_VIEW,
      content: { notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_SYSTEM_LIVE_VIEW,
        systemLiveView: { typeCode: 8, title: this.title, text: this.fileName } },
      template: { name: 'downloadTemplate', data: { title: this.title, fileName: this.fileName, progressValue: this.progress } }
    };
    notificationManager.publish(request).catch(() => {});
  }
}
