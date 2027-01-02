import { Artwork, FeedPage } from './Models';

export interface ArtworkDetailState {
  artwork?: Artwork; works: Artwork[]; busy: boolean; failed: boolean; worksFailed: boolean;
}

// 详情与作者作品分开提交，离开页面后旧请求不得更新当前作品。
export class ArtworkDetailModel {
  private generation: number = 0;
  private state: ArtworkDetailState = { works: [], busy: false, failed: false, worksFailed: false };
  private detail: (id: string) => Promise<Artwork>;
  private works: (userId: string) => Promise<FeedPage>;
  private changed: (state: ArtworkDetailState) => void;
  constructor(detail: (id: string) => Promise<Artwork>, works: (userId: string) => Promise<FeedPage>,
    changed: (state: ArtworkDetailState) => void) {
    this.detail = detail; this.works = works; this.changed = changed;
  }
  dispose(): void { ++this.generation; }
  async load(item: Artwork): Promise<void> {
    const generation = ++this.generation;
    this.state = { artwork: item, works: [], busy: true, failed: false, worksFailed: false }; this.changed(this.state);
    const author = this.works(item.userId).then((page: FeedPage) => {
      if (generation !== this.generation) return;
      this.state = { artwork: this.state.artwork, works: page.items, busy: this.state.busy,
        failed: this.state.failed, worksFailed: false }; this.changed(this.state);
    }).catch(() => {
      if (generation !== this.generation) return;
      this.state = { artwork: this.state.artwork, works: this.state.works, busy: this.state.busy,
        failed: this.state.failed, worksFailed: true }; this.changed(this.state);
    });
    try {
      const artwork = await this.detail(item.id);
      if (generation !== this.generation) return;
      this.state = { artwork: artwork, works: this.state.works, busy: false, failed: false, worksFailed: this.state.worksFailed };
    } catch (_) {
      if (generation !== this.generation) return;
      this.state = { artwork: item, works: this.state.works, busy: false, failed: true, worksFailed: this.state.worksFailed };
    }
    this.changed(this.state); await author;
  }
}

// 图片上隐藏控件后，第一次点击只唤回控件，第二次才打开原图。
export class PreviewControls {
  private timer: number = -1;
  private shown: boolean = true;
  private active: boolean = false;
  private imagesVisible: boolean = true;
  private overlay: boolean = false;
  private automatic: () => boolean;
  private changed: (shown: boolean) => void;
  private schedule: (action: () => void, delay: number) => number;
  private cancel: (id: number) => void;
  constructor(automatic: () => boolean, changed: (shown: boolean) => void,
    schedule: (action: () => void, delay: number) => number = (action: () => void, delay: number) => setTimeout(action, delay),
    cancel: (id: number) => void = (id: number) => clearTimeout(id)) {
    this.automatic = automatic; this.changed = changed; this.schedule = schedule; this.cancel = cancel;
  }
  private clear(): void { if (this.timer !== -1) this.cancel(this.timer); this.timer = -1; }
  visible(): boolean { return this.shown; }
  activate(active: boolean): void { this.active = active; if (active) this.reveal(); else this.clear(); }
  imageArea(visible: boolean): void { if (this.imagesVisible === visible) return; this.imagesVisible = visible; this.reveal(); }
  setOverlay(overlay: boolean): void { this.overlay = overlay; this.reveal(); }
  reveal(): void {
    this.clear(); this.shown = true; this.changed(true);
    if (!this.active || !this.imagesVisible || this.overlay || !this.automatic()) return;
    this.timer = this.schedule(() => { this.timer = -1; this.shown = false; this.changed(false); }, 3000);
  }
  imageTap(): boolean {
    const open = this.shown || !this.automatic(); this.reveal(); return open;
  }
}
