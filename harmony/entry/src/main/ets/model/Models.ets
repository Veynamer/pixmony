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
}
export interface FeedPage { items: Artwork[]; next: string; }
export interface TrendingTag { name: string; translation: string; preview: string; }
export interface Session {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  userId: string;
  name: string;
}
export interface RequestPlan { url: string; method: string; body: string; authenticated: boolean; }
export interface RequestArgs { userId?: string; id?: string; word?: string; next?: string; refreshToken?: string; code?: string; verifier?: string; }
