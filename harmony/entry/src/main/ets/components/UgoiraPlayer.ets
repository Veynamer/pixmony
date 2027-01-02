import { zlib } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { Artwork, UgoiraFrame } from '../model/Models';
import { Client } from '../services/Client';
import { OriginalFile } from '../services/OriginalFile';
import { ArtworkImage } from './ArtworkImage';
import { GlassIconButton } from './GlassIconButton';

@Component
export struct UgoiraPlayer {
  @Prop artwork: Artwork;
  @Prop @Watch('pause') active: boolean = true;
  onActions: () => void = () => {};
  @State private frames: ImageFrameInfo[] = [];
  @State private loading: boolean = false;
  @State private playing: boolean = false;
  @State private failed: boolean = false;
  private sequence: number = 0;
  private directory: string = '';
  private transfer: OriginalFile = new OriginalFile();
  private pause(): void { if (!this.active) this.playing = false; }
  aboutToDisappear(): void {
    ++this.sequence; this.transfer.cancel(); this.playing = false; this.frames = [];
    const directory = this.directory; this.directory = ''; if (directory) fileIo.rmdir(directory).catch(() => {});
  }
  private async play(): Promise<void> {
    if (this.loading) return;
    if (this.frames.length) { this.playing = !this.playing; return; }
    const sequence = ++this.sequence; this.loading = true; this.failed = false;
    let archive = ''; let rawPath = ''; let directory = ''; let published = false;
    try {
      const metadata = await Client.shared.ugoira(this.artwork.id);
      if (sequence !== this.sequence || !this.active) return;
      const context = this.getUIContext().getHostContext(); if (!context) throw new Error('NO_CONTEXT');
      const path = await this.transfer.fetch(context.cacheDir, metadata.url); rawPath = path;
      archive = path + '.zip'; directory = path + '-preview'; await fileIo.rename(path, archive); await fileIo.mkdir(directory);
      await zlib.decompressFile(archive, directory);
      if (sequence !== this.sequence || !this.active) return;
      this.directory = directory;
      this.frames = metadata.frames.map((frame: UgoiraFrame): ImageFrameInfo => {
        return { src: 'file://' + directory + '/' + frame.file, duration: frame.delay };
      });
      this.playing = true; published = true;
    } catch (_) { if (sequence === this.sequence) this.failed = true; }
    finally {
      OriginalFile.remove(archive); OriginalFile.remove(rawPath); if (!published && directory) fileIo.rmdir(directory).catch(() => {});
      if (sequence === this.sequence) this.loading = false;
    }
  }
  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      if (this.frames.length) {
        ImageAnimator().images(this.frames).fixedSize(true).iterations(-1).state(this.active && this.playing ? AnimationStatus.Running : AnimationStatus.Paused)
          .width('100%').height('100%').onClick(() => this.play())
      } else { ArtworkImage({ src: this.artwork.pages[0] || this.artwork.preview, large: true }).onClick(() => this.play()) }
      GlassIconButton({ glyph: this.playing ? $r('sys.symbol.pause_fill') : $r('sys.symbol.play_fill'),
        label: this.playing ? $r('app.string.pause') : $r('app.string.play'), working: this.loading, onAction: () => this.play() }).margin(12)
      if (this.failed) { Button($r('app.string.retry')).onClick(() => this.play()) }
    }.width('100%').aspectRatio(this.artwork.width > 0 && this.artwork.height > 0 ? this.artwork.width / this.artwork.height : 1)
      .gesture(LongPressGesture().onAction(this.onActions))
  }
}
