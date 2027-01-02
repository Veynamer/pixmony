import core from 'libpixmony.so';
import { image } from '@kit.ImageKit';
import { common } from '@kit.AbilityKit';
import { fileIo, fileUri, picker } from '@kit.CoreFileKit';
import { preferences } from '@kit.ArkData';
import { UgoiraFile } from './UgoiraFile';
import { Artwork, UgoiraMetadata } from '../model/Models';
import { BackgroundTransfer } from './BackgroundTransfer';
import { OriginalFile } from './OriginalFile';
import { SettingsStore } from './SettingsStore';

export interface OriginalPage { index: number; url: string; fileName: string; userId: string; expectedWidth?: number; expectedHeight?: number; animation?: UgoiraMetadata; archive?: boolean; }
export interface DownloadTask {
  key: string; artworkId: string; title: string; page: OriginalPage; destination: string;
  status: string; progress: number; bytes: number; attempt: number; error: string; width?: number; height?: number;
}

// 页面离开不取消任务；并发许可在实际执行前申请，重试沿用同一条记录。
export class DownloadQueue {
  static readonly shared: DownloadQueue = new DownloadQueue();
  private context?: common.UIAbilityContext;
  private storage?: preferences.Preferences;
  private tasks: DownloadTask[] = [];
  private running: Map<string, OriginalFile> = new Map();
  private listeners: Set<() => void> = new Set();
  private writes: Promise<void> = Promise.resolve();
  private preparing: boolean = false;
  private background: BackgroundTransfer = new BackgroundTransfer();
  init(context: common.UIAbilityContext): void {
    this.context = context; this.background.init(context);
    this.storage = preferences.getPreferencesSync(context, { name: 'pixmony-downloads' });
    try { this.tasks = JSON.parse(this.storage.getSync('tasks', '[]') as string) as DownloadTask[]; } catch (_) { this.tasks = []; }
    this.tasks.forEach((task: DownloadTask) => {
      if (task.status === 'running' || task.status === 'queued') { task.status = 'paused'; task.progress = 0; }
    });
    SettingsStore.shared.onChange((keys: string[]) => { if (keys.includes('maxConcurrentDownloads') || keys.includes('backgroundDownloads')) this.pump(); });
  }
  list(): DownloadTask[] { return JSON.parse(JSON.stringify(this.tasks)) as DownloadTask[]; }
  onChange(listener: () => void): void { this.listeners.add(listener); }
  offChange(listener: () => void): void { this.listeners.delete(listener); }
  private changed(persist: boolean = true): void {
    if (persist && this.storage) {
      this.storage.putSync('tasks', JSON.stringify(this.tasks));
      this.writes = this.writes.catch(() => {}).then(() => this.storage?.flush());
    }
    const pending = this.tasks.filter((task: DownloadTask) => task.status === 'running' || task.status === 'queued');
    this.background.setActive(pending.length > 0 && SettingsStore.shared.bool('backgroundDownloads', true));
    if (pending.length) this.background.update('Pixmony', pending[0].page.fileName,
      pending.reduce((value: number, task: DownloadTask) => value + task.progress, 0) / pending.length);
    this.listeners.forEach((listener: () => void) => listener());
  }
  async enqueue(artwork: Artwork, indices: number[], animation?: UgoiraMetadata): Promise<number> {
    if (!this.context || this.preparing) throw new Error('DOWNLOAD_BUSY');
    this.preparing = true;
    try {
      const settings = SettingsStore.shared;
      const pages = JSON.parse(core.dispatch('downloadPages', JSON.stringify({ artwork: artwork, indices: indices,
        format: settings.text('fileNameFormat', '{illust_id}_p{index}'), animation: animation, ugoiraFormat: settings.text('ugoiraFormat', 'gif') }))) as OriginalPage[];
      let targets: string[] = [];
      let directory = '';
      if (settings.bool('saveAskEveryTime')) {
        const options = new picker.DocumentSaveOptions(); options.newFileNames = pages.map((page: OriginalPage) => page.fileName);
        targets = await new picker.DocumentViewPicker(this.context).save(options);
        if (targets.length === 0) return 0;
        if (targets.length !== pages.length) throw new Error('SAVE_TARGET_MISMATCH');
      } else {
        directory = settings.text('downloadDirectory');
        if (!directory) {
          const options = new picker.DocumentSaveOptions(); options.pickerMode = picker.DocumentPickerMode.DOWNLOAD;
          const result = await new picker.DocumentViewPicker(this.context).save(options);
          if (result.length === 0) return 0;
          directory = result[0]; await settings.set('downloadDirectory', directory);
        }
        if (settings.bool('downloadSubFolderByUser')) {
          directory += '/' + artwork.userId;
          const path = new fileUri.FileUri(directory).path;
          if (!await fileIo.access(path)) await fileIo.mkdir(path, true);
        }
      }
      let count = 0;
      for (let index = 0; index < pages.length; ++index) {
        const page = pages[index]; const key = artwork.id + ':' + page.index.toString();
        const existing = this.tasks.find((task: DownloadTask) => task.key === key);
        if (existing && (existing.status === 'running' || existing.status === 'queued')) continue;
        const target = targets.length > 0 ? targets[index] : new fileUri.FileUri(directory + '/' + encodeURIComponent(page.fileName)).path;
        if (existing?.status === 'success' && existing.destination === target && settings.bool('skipExisting', true) && await fileIo.access(target)) continue;
        // 新尝试只能在旧任务完成清理后入队，旧回调无法写入替换后的任务。
        const task: DownloadTask = { key: key, artworkId: artwork.id, title: artwork.title, page: page, destination: target,
          status: 'queued', progress: 0, bytes: 0, attempt: (existing?.attempt ?? 0) + 1, error: '' };
        this.tasks = this.tasks.filter((old: DownloadTask) => old.key !== key); this.tasks.push(task); ++count;
      }
      this.changed(); this.pump(); return count;
    } finally { this.preparing = false; }
  }
  cancel(key: string): void {
    const task = this.tasks.find((entry: DownloadTask) => entry.key === key);
    if (!task || (task.status !== 'running' && task.status !== 'queued')) return;
    task.status = 'paused'; this.running.get(key)?.cancel(); this.changed(); this.pump();
  }
  retry(key: string): void {
    const task = this.tasks.find((entry: DownloadTask) => entry.key === key);
    if (!task || task.status === 'queued' || task.status === 'success') return;
    this.running.get(key)?.cancel();
    ++task.attempt; task.status = 'queued'; task.progress = 0; task.error = ''; this.changed(); this.pump();
  }
  remove(key: string): void {
    this.cancel(key); this.tasks = this.tasks.filter((task: DownloadTask) => task.key !== key); this.changed();
  }
  clearFinished(): void { this.tasks = this.tasks.filter((task: DownloadTask) => task.status !== 'success'); this.changed(); }
  private pump(): void {
    if (!this.context) return;
    const limit = Math.max(1, Math.min(6, SettingsStore.shared.number('maxConcurrentDownloads', 2)));
    while (this.running.size < limit) {
      const task = this.tasks.find((entry: DownloadTask) => entry.status === 'queued' && !this.running.has(entry.key));
      if (!task) return;
      const transfer = new OriginalFile(); this.running.set(task.key, transfer); task.status = 'running';
      this.changed(); this.execute(task, transfer);
    }
  }
  private async execute(task: DownloadTask, transfer: OriginalFile): Promise<void> {
    let path = ''; let partial = ''; let wroteTarget = false;
    const attempt = task.attempt;
    const active = (): boolean => this.tasks.includes(task) && task.attempt === attempt && task.status === 'running';
    try {
      path = await transfer.fetch(this.context?.cacheDir ?? '', task.page.url, (received: number, total: number) => {
        if (!active()) return; task.bytes = received; task.progress = total > 0 ? received / total : 0; this.changed(false);
      });
      if (!active()) return;
      if (task.page.animation) path = await UgoiraFile.gif(path, task.page.animation, active);
      if (!active()) return;
      if (!task.page.archive) {
      const source = image.createImageSource(path);
      try {
        const info = await source.getImageInfo();
        if ((task.page.expectedWidth ?? 0) > info.size.width || (task.page.expectedHeight ?? 0) > info.size.height) throw new Error('ORIGINAL_RESOLUTION_MISMATCH');
        task.width = info.size.width; task.height = info.size.height;
      } finally { source.release(); }
      }
      if (!active()) return;
      if (task.destination.startsWith('file://')) {
        const target = await fileIo.open(task.destination, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
        try { await fileIo.copyFile(path, target.fd); wroteTarget = true; } finally { await fileIo.close(target); }
      } else {
        // 下载文件完整后，在目标目录内生成临时副本，再原子提交最终文件名。
        partial = task.destination + '.pixmony-' + Date.now().toString() + '.tmp';
        await fileIo.copyFile(path, partial);
        if (!active()) return;
        await fileIo.rename(partial, task.destination); partial = ''; wroteTarget = true;
      }
      if (!active()) {
        if (wroteTarget) { try { await fileIo.unlink(task.destination); } catch (_) {} }
        return;
      }
      task.status = 'success'; task.progress = 1; task.bytes = (await fileIo.stat(path)).size; this.changed();
    } catch (error) {
      if (active()) { task.status = 'failed'; task.error = (error as Error).message === 'UGOIRA_MEMORY_LIMIT' ? 'UGOIRA_MEMORY_LIMIT' : 'DOWNLOAD_FAILED'; this.changed(); }
    } finally {
      OriginalFile.remove(path); OriginalFile.remove(partial);
      if (this.running.get(task.key) === transfer) this.running.delete(task.key);
      this.pump();
    }
  }
}
