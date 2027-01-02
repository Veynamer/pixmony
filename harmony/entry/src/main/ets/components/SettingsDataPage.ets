import { ArtworkNavigation } from '../model/ArtworkNavigation';
import { HdsNavDestination } from '@kit.UIDesignKit';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { Artwork, Novel, CloudMuteEntry } from '../model/Models';
import { DownloadQueue, DownloadTask } from '../services/DownloadQueue';
import { HistoryStore, HistoryEntry } from '../services/HistoryStore';
import { AccountStore, SavedAccount } from '../services/AccountStore';
import { AiClient, TranslationEntry } from '../services/AiClient';
import { Client } from '../services/Client';
import { SettingsStore } from '../services/SettingsStore';
import { glassTitle } from './NativeStyle';
import { ArtworkImage } from './ArtworkImage';

@Component
export struct SettingsDataPage {
  mode: string = '';
  onOpen: (artwork: Artwork) => void = () => {};
  onNovel: (novel: Novel) => void = () => {};
  onLogin: () => void = () => {};
  onChanged: () => void = () => {};
  @State private downloads: DownloadTask[] = [];
  @State private history: HistoryEntry[] = [];
  @State private accounts: SavedAccount[] = [];
  @State private translations: TranslationEntry[] = [];
  @State private cloud: CloudMuteEntry[] = [];
  @State private cloudCount: number = 0;
  @State private cloudLimit: number = 0;
  @State private cloudKind: string = 'tags';
  private generation: number = 0;
  @State private values: string[] = [];
  @State private input: string = '';
  @State private busy: boolean = false;
  @State private failed: boolean = false;
  @State private diagnostic: string = '';
  private changed: () => void = () => { this.downloads = DownloadQueue.shared.list(); };
  aboutToAppear(): void { if (this.mode === 'downloads') DownloadQueue.shared.onChange(this.changed); }
  aboutToDisappear(): void { ++this.generation; DownloadQueue.shared.offChange(this.changed); }
  private kind(): string { return this.mode === 'blockedUsers' ? 'users' : this.mode === 'blockedTags' ? 'tags' : this.mode === 'blockedNovels' ? 'novels' : 'artworks'; }
  private load(): void {
    if (this.mode === 'downloads') this.downloads = DownloadQueue.shared.list();
    else if (this.mode === 'accounts') this.accounts = AccountStore.shared.list();
    else if (this.mode === 'history') this.history = HistoryStore.shared.list(Client.shared.userId());
    else if (this.mode === 'aiData') this.translations = AiClient.shared.list(Client.shared.userId());
    if (this.mode.startsWith('blocked')) this.values = Client.shared.blockedEntries(this.kind());
    if (this.mode === 'cloudMutes') this.loadCloud();
    if (this.mode === 'aiModels') this.models();
    if (this.mode === 'networkDiagnostic') this.diagnose();
  }
  private async loadCloud(): Promise<void> {
    this.busy = true; this.failed = false; const generation = ++this.generation;
    try {
      const data = await Client.shared.cloudMutes();
      if (generation === this.generation) { this.cloud = data.items; this.cloudCount = data.count; this.cloudLimit = data.limit; }
    } catch (_) { if (generation === this.generation) this.failed = true; }
    finally { if (generation === this.generation) this.busy = false; }
  }
  private async changeCloud(kind: string, value: string, blocked: boolean): Promise<void> {
    if (this.busy || !value.trim()) return;
    this.busy = true; this.failed = false;
    try {
      await Client.shared.editCloudMute(kind, value.trim(), blocked); this.input = ''; this.cloud = []; await this.loadCloud(); this.onChanged();
    } catch (_) { this.failed = true; } finally { this.busy = false; }
  }
  private async importCloud(): Promise<void> {
    if (this.busy) return; this.busy = true; this.failed = false;
    try { for (const entry of this.cloud) await Client.shared.setBlocked(entry.kind, entry.id, true); this.onChanged(); }
    catch (_) { this.failed = true; } finally { this.busy = false; }
  }
  private async models(): Promise<void> {
    this.busy = true; this.failed = false;
    try { this.values = await AiClient.shared.models(); } catch (_) { this.failed = true; }
    finally { this.busy = false; }
  }
  private async diagnose(): Promise<void> {
    this.busy = true; this.failed = false;
    try { const started = Date.now(); await Client.shared.profile(); this.diagnostic = 'App API: ' + (Date.now() - started).toString() + ' ms'; }
    catch (_) { this.failed = true; } finally { this.busy = false; }
  }
  private async block(value: string, blocked: boolean): Promise<void> {
    if (!value.trim()) return; this.busy = true;
    try { await Client.shared.setBlocked(this.kind(), value.trim(), blocked); this.values = Client.shared.blockedEntries(this.kind()); this.input = ''; this.onChanged(); }
    catch (_) { this.failed = true; } finally { this.busy = false; }
  }
  private async account(id: string, remove: boolean): Promise<void> {
    this.busy = true; this.failed = false;
    try {
      if (remove) { if (Client.shared.userId() === id) await Client.shared.logout(); await AccountStore.shared.remove(id); }
      else await Client.shared.activateAccount(id);
      this.accounts = AccountStore.shared.list(); this.onChanged();
    } catch (_) { this.failed = true; } finally { this.busy = false; }
  }
  private status(status: string): ResourceStr {
    if (status === 'success') return $r('app.string.download_status_success');
    if (status === 'running') return $r('app.string.download_status_running');
    if (status === 'queued') return $r('app.string.download_status_pending');
    if (status === 'paused') return $r('app.string.download_status_paused');
    return $r('app.string.download_status_failed');
  }
  private title(): ResourceStr {
    if (this.mode === 'cloudMutes') return $r('app.string.cloud_mute_title');
    if (this.mode === 'downloads') return $r('app.string.downloads_title');
    if (this.mode === 'history') return $r('app.string.history_setting');
    if (this.mode === 'accounts') return $r('app.string.switch_account');
    if (this.mode === 'aiModels') return $r('app.string.ai_model');
    if (this.mode === 'aiData') return $r('app.string.ai_translation_data_title');
    if (this.mode === 'networkDiagnostic') return $r('app.string.network_diagnostic_title');
    if (this.mode === 'blockedUsers') return $r('app.string.block_user');
    if (this.mode === 'blockedTags') return $r('app.string.block_tags');
    if (this.mode === 'blockedNovels') return $r('app.string.block_novel');
    return $r('app.string.block_illust');
  }
  build() {
    HdsNavDestination() {
      List({ space: 12 }) {
        if (this.mode === 'downloads') {
          ListItem() { Button($r('app.string.clear_completed_downloads')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => DownloadQueue.shared.clearFinished()) }
          ForEach(this.downloads, (task: DownloadTask) => {
            ListItem() {
              Column({ space: 8 }) {
                Text(task.title + ' · ' + (task.page.index + 1).toString()).fontWeight(FontWeight.Medium).width('100%')
                Text(task.page.fileName).fontSize(12).width('100%').copyOption(CopyOptions.InApp)
                if (task.error === 'UGOIRA_MEMORY_LIMIT') { Text($r('app.string.ugoira_memory_limit')).fontSize(12) }
                if (task.width && task.height) { Text(task.width.toString() + ' × ' + task.height.toString()).fontSize(12) }
                Row() {
                  Text(this.status(task.status)).layoutWeight(1)
                  Text((task.bytes / 1024 / 1024).toFixed(1) + ' MB')
                }.width('100%')
                if (task.status === 'running') { Progress({ value: task.progress * 100, total: 100, type: ProgressType.Linear }).width('100%') }
                Row({ space: 8 }) {
                  if (task.status === 'running' || task.status === 'queued') { Button($r('app.string.cancel')).onClick(() => DownloadQueue.shared.cancel(task.key)) }
                  else if (task.status !== 'success') { Button($r('app.string.retry')).onClick(() => DownloadQueue.shared.retry(task.key)) }
                  Button($r('app.string.remove')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => DownloadQueue.shared.remove(task.key))
                }
              }.padding(16).borderRadius(16).backgroundColor($r('sys.color.ohos_id_color_background')).width('100%').alignItems(HorizontalAlign.Start)
            }
          }, (task: DownloadTask) => task.key)
          if (!this.downloads.length) { ListItem() { Text($r('app.string.empty')).padding(24) } }
        } else if (this.mode === 'cloudMutes') {
          ListItem() {
            Column({ space: 12 }) {
              Text(this.cloudCount.toString() + ' / ' + this.cloudLimit.toString())
              Select([{ value: $r('app.string.block_tags') }, { value: $r('app.string.block_user') }]).selected(this.cloudKind === 'tags' ? 0 : 1)
                .value(this.cloudKind === 'tags' ? $r('app.string.block_tags') : $r('app.string.block_user'))
                .onSelect((index: number) => { this.cloudKind = index === 0 ? 'tags' : 'users'; })
              TextInput({ text: this.input }).onChange((value: string) => { this.input = value; }).width('100%')
              Button($r('app.string.add')).enabled(!this.busy && this.cloudCount < this.cloudLimit)
                .onClick(() => this.changeCloud(this.cloudKind, this.input, true))
              Button($r('app.string.cloud_mute_import')).enabled(!this.busy).onClick(() => this.importCloud())
              Button($r('app.string.retry')).enabled(!this.busy).onClick(() => this.loadCloud())
            }.padding(16).width('100%')
          }
          ForEach(this.cloud, (entry: CloudMuteEntry) => {
            ListItem() {
              Row({ space: 12 }) {
                Text(entry.name + (entry.kind === 'users' ? ' · ' + entry.id : '')).layoutWeight(1)
                Button($r('app.string.remove')).enabled(!this.busy).onClick(() => this.changeCloud(entry.kind, entry.id, false))
              }.padding(16).width('100%')
            }
          }, (entry: CloudMuteEntry) => entry.kind + ':' + entry.id)
        } else if (this.mode === 'history') {
          ForEach(this.history, (entry: HistoryEntry) => {
            ListItem() {
              Row({ space: 12 }) {
                ArtworkImage({ src: entry.artwork?.preview ?? entry.novel?.preview ?? '' }).width(64).height(64).borderRadius(12).clip(true)
                Column({ space: 4 }) {
                  Text(entry.artwork?.title ?? entry.novel?.title ?? entry.id).maxLines(2)
                  Text(entry.artwork?.author ?? entry.novel?.author ?? '').fontSize(12).fontColor($r('sys.color.ohos_id_color_text_secondary'))
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              }.width('100%').padding(12).onClick(() => { if (entry.artwork) { ArtworkNavigation.stage(this.history.filter((value: HistoryEntry) => !!value.artwork).map((value: HistoryEntry) => value.artwork as Artwork)); this.onOpen(entry.artwork); } else if (entry.novel) this.onNovel(entry.novel); })
            }
          }, (entry: HistoryEntry) => entry.kind + entry.id)
          if (!this.history.length) { ListItem() { Text($r('app.string.empty')).padding(24) } }
          if (SettingsStore.shared.bool('historyCloudEnabled', true)) {
            ListItem() { Button($r('app.string.enable_cloud_history')).onClick(() => this.cloudHistory()) }
          }
        } else if (this.mode === 'accounts') {
          ListItem() { Button($r('app.string.add_account')).width('100%').onClick(this.onLogin) }
          ForEach(this.accounts, (account: SavedAccount) => {
            ListItem() {
              Row({ space: 12 }) {
                Button(account.name + ' · ' + account.id).layoutWeight(1).enabled(!this.busy).onClick(() => this.account(account.id, false))
                Button($r('app.string.remove')).enabled(!this.busy).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => this.confirmRemove(account.id))
              }.width('100%')
            }
          }, (account: SavedAccount) => account.id)
        } else if (this.mode === 'aiData') {
          ListItem() { Button($r('app.string.clear')).onClick(() => this.clearTranslations()) }
          ForEach(this.translations, (entry: TranslationEntry) => {
            ListItem() {
              Column({ space: 8 }) {
                Text(entry.title).fontWeight(FontWeight.Medium)
                Text(entry.model).fontSize(12).fontColor($r('sys.color.ohos_id_color_text_secondary'))
                Text(entry.text).maxLines(6).copyOption(CopyOptions.InApp)
              }.padding(16).width('100%').alignItems(HorizontalAlign.Start)
            }
          }, (entry: TranslationEntry) => entry.key)
          if (!this.translations.length) { ListItem() { Text($r('app.string.empty')).padding(24) } }
        } else if (this.mode === 'networkDiagnostic') {
          ListItem() { Text(this.diagnostic).copyOption(CopyOptions.InApp).padding(16) }
          ListItem() { Button($r('app.string.retry')).onClick(() => this.diagnose()).enabled(!this.busy) }
        } else {
          if (this.mode.startsWith('blocked')) {
            ListItem() {
              Row({ space: 8 }) {
                TextInput({ text: this.input, placeholder: this.title() }).layoutWeight(1).onChange((value: string) => { this.input = value; })
                Button($r('app.string.add')).enabled(!this.busy).onClick(() => this.block(this.input, true))
              }.width('100%')
            }
          }
          ForEach(this.values, (value: string) => {
            ListItem() {
              Row() {
                Text(value).layoutWeight(1).copyOption(CopyOptions.InApp)
                Button(this.mode === 'aiModels' ? $r('app.string.confirm') : $r('app.string.remove')).enabled(!this.busy)
                  .buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => { if (this.mode === 'aiModels') this.selectModel(value); else this.block(value, false); })
              }.padding(16).width('100%')
            }
          }, (value: string) => value)
          if (!this.values.length && !this.busy) { ListItem() { Text($r('app.string.empty')).padding(24) } }
        }
        if (this.busy) { ListItem() { LoadingProgress().width(32).height(32) } }
        if (this.failed) { ListItem() { Text($r('app.string.request_failed')).padding(16) } }
      }.width('100%').height('100%').padding({ left: 16, right: 16 }).contentStartOffset(16).contentEndOffset(32).clip(false)
    }.backgroundColor($r('sys.color.ohos_id_color_sub_background')).titleBar(glassTitle(this.title())).onShown(() => this.load()).onHidden(() => { ++this.generation; this.busy = false; })
  }
  private async cloudHistory(): Promise<void> {
    this.busy = true; this.failed = false;
    try {
      const page = await Client.shared.feed('history', {});
      this.history = page.items.map((artwork: Artwork): HistoryEntry => { return { id: artwork.id, kind: 'illust', time: 0, artwork: artwork }; });
    } catch (_) { this.failed = true; } finally { this.busy = false; }
  }
  private async selectModel(value: string): Promise<void> { await SettingsStore.shared.set('aiModel', value); this.onChanged(); }
  private async clearTranslations(): Promise<void> {
    await AiClient.shared.clear(Client.shared.userId()); this.translations = [];
  }
  private confirmRemove(id: string): void {
    this.getUIContext().showAlertDialog({ title: $r('app.string.remove'), message: id,
      primaryButton: { value: $r('app.string.cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.remove'), action: () => { this.account(id, true); } } });
  }
}
