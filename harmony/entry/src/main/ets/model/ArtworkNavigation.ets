import { Artwork } from './Models';

export interface ArtworkRoute { items: Artwork[]; index: number; }

// 打开时固定来源列表，返回仍由原列表保留滚动位置。
export class ArtworkNavigation {
  private static pending: Artwork[] = [];
  static stage(items: Artwork[]): void { ArtworkNavigation.pending = items.slice(); }
  static route(item: Artwork): ArtworkRoute {
    const items = ArtworkNavigation.pending; ArtworkNavigation.pending = [];
    const index = items.findIndex((value: Artwork) => value.id === item.id);
    if (index < 0) return { items: [item], index: 0 };
    items[index] = item; return { items: items, index: index };
  }
}
