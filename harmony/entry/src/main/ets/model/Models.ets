export interface Artwork {
  id: string;
  title: string;
  author: string;
  userId: string;
  preview: string;
  pages: string[];
  bookmarked: boolean;
  type: string;
  pageCount: number;
}
export interface FeedPage { items: Artwork[]; next: string; }
export interface Session {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  userId: string;
  name: string;
}
export interface RequestPlan { url: string; method: string; body: string; authenticated: boolean; }
export interface RequestArgs { userId?: string; id?: string; word?: string; next?: string; refreshToken?: string; code?: string; verifier?: string; }
