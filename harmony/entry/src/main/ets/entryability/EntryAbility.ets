import { UIAbility } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { SettingsStore } from '../services/SettingsStore';
import { AiClient } from '../services/AiClient';
import { HistoryStore } from '../services/HistoryStore';
import { DownloadQueue } from '../services/DownloadQueue';
import { Client } from '../services/Client';

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(stage: window.WindowStage): void {
    SettingsStore.shared.init(this.context);
    AiClient.shared.init(this.context);
    HistoryStore.shared.init(this.context);
    DownloadQueue.shared.init(this.context);
    Client.shared.init(this.context).then(() => {
      stage.loadContent('pages/Index');
    }).catch(() => {
      stage.loadContent('pages/Index');
    });
  }
}
