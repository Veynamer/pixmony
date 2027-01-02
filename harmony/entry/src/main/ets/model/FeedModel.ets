import { Artwork, Identified, FeedPage, RequestArgs } from './Models';

export interface FeedState<T extends Identified = Artwork> {
  items: T[];
  next: string;
  busy: boolean;
  failed: boolean;
  singlePage?: boolean;
}

// 分页状态独立于组件，重置后旧请求不得覆盖新会话或搜索结果。
export class FeedModel<T extends Identified = Artwork> {
  private fetch: (operation: string, args: RequestArgs) => Promise<FeedPage<T>>;
  private changed: (state: FeedState<T>) => void;
  private operation: string = '';
  private args: RequestArgs = {};
  private state: FeedState<T> = { items: [], next: '', busy: false, failed: false };
  private generation: number = 0;
  private active: boolean = false;
  private lastVisible: number = -1;
  private cursors: Set<string> = new Set();
  private manual: boolean = false;
  private additions: Map<string, T> = new Map();
  private removed: Set<string> = new Set();
  private pages: FeedState<T>[] = [];
  private pageIndex: number = -1;
  setManualPaging(manual: boolean): void { this.manual = manual; }
  pageNumber(): number { return this.pageIndex + 1; }
  previousPage(): void {
    if (!this.manual || this.state.busy || this.pageIndex <= 0) return;
    this.state = this.pages[--this.pageIndex]; this.changed(this.state);
  }
  nextPage(): void {
    if (!this.manual || this.state.busy) return;
    if (this.pageIndex + 1 < this.pages.length) { this.state = this.pages[++this.pageIndex]; this.changed(this.state); }
    else this.load(true);
  }

  constructor(fetch: (operation: string, args: RequestArgs) => Promise<FeedPage<T>>, changed: (state: FeedState<T>) => void) {
    this.fetch = fetch; this.changed = changed;
  }
  reset(operation: string, args: RequestArgs): void {
    ++this.generation;
    this.operation = operation; this.args = args;
    this.additions.clear(); this.removed.clear();
    this.lastVisible = -1; this.cursors.clear(); this.pages = []; this.pageIndex = -1;
    this.state = { items: [], next: '', busy: false, failed: false };
    this.changed(this.state);
    if (this.active) this.load(false);
  }
  activate(active: boolean): void {
    this.active = active;
    if (!active) return;
    if (this.state.items.length === 0 && !this.state.failed) this.load(false);
    else this.appendIfVisible();
  }
  dispose(): void { ++this.generation; this.active = false; }
  visible(index: number): void { this.lastVisible = index; this.appendIfVisible(); }
  retain(predicate: (item: T) => boolean): void {
    const items = this.state.items.filter(predicate);
    if (items.length === this.state.items.length) return;
    this.state = { items: items, next: this.state.next, busy: this.state.busy, failed: this.state.failed, singlePage: this.state.singlePage };
    this.lastVisible = Math.min(this.lastVisible, items.length - 1);
    this.changed(this.state);
  }
  remove(id: string): void {
    this.removed.add(id); this.additions.delete(id); this.retain((item: T) => item.id !== id);
  }
  prepend(item: T): void {
    this.removed.delete(item.id); this.additions.set(item.id, item);
    const items = [item, ...this.state.items.filter((value: T) => value.id !== item.id)];
    this.state = { items: items, next: this.state.next, busy: this.state.busy, failed: this.state.failed, singlePage: this.state.singlePage };
    this.changed(this.state);
  }
  retry(): void { this.load(this.state.items.length > 0); }
  refresh(): void { this.load(false); }
  private appendIfVisible(): void {
    if (!this.manual && this.state.items.length > 0 && !this.state.failed && this.lastVisible >= this.state.items.length - 4) this.load(true);
  }
  private async load(append: boolean): Promise<void> {
    if (!this.active || this.state.busy || !this.operation || (append && !this.state.next)) return;
    const generation = this.generation;
    const cursor = append ? this.state.next : '';
    this.state = { items: this.state.items, next: this.state.next, busy: true, failed: false, singlePage: this.state.singlePage };
    this.changed(this.state);
    try {
      const page = await this.fetch(append ? 'next' : this.operation, append ? { next: cursor } : this.args);
      if (generation !== this.generation) return;
      const items: T[] = append && !this.manual ? this.state.items.slice() : Array.from(this.additions.values()).reverse();
      const ids: Set<string> = new Set();
      items.forEach((item: T) => ids.add(item.id));
      page.items.forEach((item: T) => { if (!ids.has(item.id) && !this.removed.has(item.id)) { ids.add(item.id); items.push(item); } });
      if (!append) { this.cursors.clear(); this.lastVisible = -1; }
      else this.cursors.add(cursor);
      // 服务端重复游标时停止，避免自动滚动触发无限请求。
      const next = this.cursors.has(page.next) ? '' : page.next;
      this.state = { items: items, next: next, busy: false, failed: false, singlePage: page.singlePage };
      if (this.manual) {
        if (!append) { this.pages = []; this.pageIndex = -1; }
        this.pages = this.pages.slice(0, this.pageIndex + 1); this.pages.push(this.state); ++this.pageIndex;
      }
    } catch (_) {
      if (generation !== this.generation) return;
      this.state = { items: this.state.items, next: this.state.next, busy: false, failed: true, singlePage: this.state.singlePage };
    }
    if (generation !== this.generation) return;
    this.changed(this.state);
    this.appendIfVisible();
  }
}
