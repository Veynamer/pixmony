import { UIAbility } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { Client } from '../services/Client';

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(stage: window.WindowStage): void {
    Client.shared.init(this.context).then(() => {
      stage.loadContent('pages/Index');
    }).catch(() => {
      stage.loadContent('pages/Index');
    });
  }
}
