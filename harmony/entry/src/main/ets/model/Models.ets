export interface Artwork {
  id: string;
  title: string;
  author: string;
  userId: string;
  preview: string;
  pages: string[];
  originalPages: string[];
  mediumPages?: string[];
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
  xRestrict?: number;
  translatedTags?: SearchSuggestion[];
  followed?: boolean;
  comments?: number;
  series?: WorkSeries;
}
export interface UserProfile {
  id: string;
  name: string;
  avatar: string;
  comment: string;
  works: number;
  following: number;
  premium: boolean;
  account?: string;
  background?: string;
  followed?: boolean;
  illustrations?: number;
  mangaCount?: number;
  novelCount?: number;
  fields?: ProfileField[];
  workspace?: ProfileField[];
  workspaceImage?: string;
}
export interface ProfileField { key: string; value: string; action: string; }
export interface WorkSeries { id: string; title: string; caption: string; preview: string; count: number; kind: string; }
export interface CollectionRoute { operation: string; args: RequestArgs; title: ResourceStr; }
export interface ReportTopic { id: number; title: string; }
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
export interface Novel { xRestrict?: number; id: string; title: string; author: string; userId: string; preview: string; caption: string; tags: string[]; bookmarked?: boolean; series?: WorkSeries; }
export interface SearchHit extends Identified { artwork?: Artwork; user?: UserProfile; novel?: Novel; series?: WorkSeries; }
export interface RequestArgs {
  userId?: string; id?: string; word?: string; next?: string; refreshToken?: string; code?: string; verifier?: string;
  kind?: string; target?: string; sort?: string; hideAi?: boolean; startDate?: string; endDate?: string; bookmarkTag?: string; premium?: boolean;
  bookmarkMin?: number; bookmarkMax?: number;
  restrict?: string; language?: string; topicId?: number; description?: string;
  tags?: string[]; comment?: string; commentId?: string; parentCommentId?: string; stampId?: number;
}

export interface UgoiraFrame { file: string; delay: number; }
export interface UgoiraMetadata { url: string; frames: UgoiraFrame[]; }

export interface CloudMuteEntry { id: string; name: string; kind: string; }
export interface CloudMuteList { items: CloudMuteEntry[]; limit: number; count: number; }

export interface BookmarkDetail { bookmarked: boolean; restrict: string; tags: string[]; suggestions: string[]; }
export interface ArtworkComment extends Identified {
  text: string; date: string; userId: string; name: string; avatar: string; hasReplies: boolean; stamp: string; parent?: ArtworkComment;
}
export interface CommentRoute { artworkId: string; parent?: ArtworkComment; }
export interface CommentSticker { id: number; url: string; slug: string; }
export interface MangaContext { title: string; order: number; prev?: Artwork; next?: Artwork; }
