import { SearchSuggestion } from './Models';

export interface CompletionToken { word: string; start: number; end: number; }
export function completionToken(text: string, selectionStart: number, selectionEnd: number): CompletionToken {
  let start = Math.max(0, Math.min(text.length, selectionStart));
  let end = Math.max(start, Math.min(text.length, selectionEnd));
  while (start > 0 && !/\s/.test(text[start - 1])) --start;
  while (end < text.length && !/\s/.test(text[end])) ++end;
  if (start < end && text[start] === '-') ++start;
  return { word: text.slice(start, end), start: start, end: end };
}
export function replaceCompletion(text: string, start: number, end: number, word: string): string {
  const token = completionToken(text, start, end);
  return (text.slice(0, token.start) + word + text.slice(token.end)).trimEnd();
}

// 输入、光标或页面变化后使旧补全失效，保留 PiPixiv 的 300 毫秒防抖。
export class SearchInputModel {
  private fetch: (word: string) => Promise<SearchSuggestion[]>;
  private changed: (items: SearchSuggestion[], failed: boolean) => void;
  private timer: number = -1;
  private generation: number = 0;
  constructor(fetch: (word: string) => Promise<SearchSuggestion[]>, changed: (items: SearchSuggestion[], failed: boolean) => void) {
    this.fetch = fetch; this.changed = changed;
  }
  clear(): void {
    ++this.generation;
    if (this.timer !== -1) clearTimeout(this.timer);
    this.timer = -1;
    this.changed([], false);
  }
  update(word: string): void {
    this.clear();
    if (!word.trim()) return;
    const generation = this.generation;
    this.timer = setTimeout(() => { this.timer = -1; this.load(word, generation); }, 300);
  }
  private async load(word: string, generation: number): Promise<void> {
    try {
      const items = await this.fetch(word);
      if (generation === this.generation) this.changed(items, false);
    } catch (_) { if (generation === this.generation) this.changed([], true); }
  }
}
