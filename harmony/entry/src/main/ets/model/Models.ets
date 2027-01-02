export interface Artwork {
  id: string;
  title: string;
  author: string;
  userId: string;
  preview: string;
  pages: string[];
  originalPages: string[];
  bookmarked: boolean;
  type: string;
  pageCount: number;
  avatar: string;
  caption: string;
  tags: string[];
  views: number;
  bookmarks: number;
  created: string;
  width: number;
  height: number;
}
export interface UserProfile {
  id: string;
  name: string;
  avatar: string;
  comment: string;
  works: number;
  following: number;
  premium: boolean;
}
export interface Identified { id: string; }
export interface FeedPage<T extends Identified = Artwork> { items: T[]; next: string; singlePage?: boolean; }
export interface TrendingTag { name: string; translation: string; preview: string; }
export interface Session {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  userId: string;
  name: string;
}
export interface RequestPlan { url: string; method: string; body: string; authenticated: boolean; }
export interface SearchRoute { word: string; kind: string; byId: boolean; }
export interface SearchFilter {
  target: string; sort: string; hideAi: boolean; startDate: string; endDate: string; bookmarkTag: string;
  bookmarkMin?: number; bookmarkMax?: number;
}
export interface SearchSuggestion { name: string; translation: string; }
export interface Novel { id: string; title: string; author: string; userId: string; preview: string; caption: string; tags: string[]; }
export interface SearchHit extends Identified { artwork?: Artwork; user?: UserProfile; novel?: Novel; }
export interface RequestArgs {
  userId?: string; id?: string; word?: string; next?: string; refreshToken?: string; code?: string; verifier?: string;
  kind?: string; target?: string; sort?: string; hideAi?: boolean; startDate?: string; endDate?: string; bookmarkTag?: string; premium?: boolean;
  bookmarkMin?: number; bookmarkMax?: number;
}
