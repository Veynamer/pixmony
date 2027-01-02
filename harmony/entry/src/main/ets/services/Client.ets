import core from 'libpixmony.so';
import { http } from '@kit.NetworkKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { Artwork, FeedPage, UserProfile, Session, RequestArgs, RequestPlan, TrendingTag, SearchHit, SearchSuggestion, Novel, ReportTopic, UgoiraMetadata, CloudMuteList, BookmarkDetail, ArtworkComment, CommentSticker, MangaContext } from '../model/Models';
import { SettingsStore } from './SettingsStore';
import { AccountStore } from './AccountStore';
import { HistoryStore } from './HistoryStore';
import { Vault } from './Vault';
import { UserStore } from './UserStore';

export class Client {
  static readonly shared: Client = new Client();
  private session?: Session;
  private savedToken: string = '';
  private deadline: number = 0;
  private generation: number = 0;
  private authFlight?: Promise<void>;
  private premium?: boolean;
  private bookmarks: Map<string, boolean> = new Map();
  private bookmarkVisibility: Map<string, string> = new Map();
  private follows: Map<string, boolean> = new Map();
  private followFlights: Map<string, Promise<void>> = new Map();
  private users?: UserStore;
  private requests: Set<http.HttpRequest> = new Set();

  async init(_context: common.UIAbilityContext): Promise<void> {
    this.users = new UserStore(_context); AccountStore.shared.init(_context);
    this.savedToken = await Vault.read();
  }
  signedIn(): boolean { return this.savedToken.length > 0; }
  name(): string { return this.session?.name ?? ''; }
  userId(): string { return this.session?.userId ?? ''; }
  private async headers(token: string): Promise<Record<string, string>> {
    const time = new Date().toISOString().replace(/\.\d{3}Z$/, '+00:00');
    const digest = cryptoFramework.createMd('MD5');
    await digest.update({ data: new util.TextEncoder().encodeInto(time +
      '28c1fdd170a5204386cb1313c7077b34f83e4aaf4aa829ce78c231e05b0bae2c') });
    const hash = await digest.digest();
    let hex = '';
    hash.data.forEach((value: number) => { hex += value.toString(16).padStart(2, '0'); });
    let result: Record<string, string> = {
      'User-Agent': 'PixivAndroidApp/5.0.234 (Android 14; Pixmony)',
      'App-OS': 'android', 'App-OS-Version': '14', 'App-Version': '5.0.234',
      'Accept-Language': 'en_US', 'App-Accept-Language': 'en',
      'X-Client-Time': time, 'X-Client-Hash': hex,
      'Content-Type': 'application/x-www-form-urlencoded'
    };
    if (token.length > 0) result['Authorization'] = 'Bearer ' + token;
    return result;
  }
  private async send(plan: RequestPlan, token: string): Promise<string> {
    const headers: Record<string, string> = plan.url.startsWith('https://www.pixiv.net/ajax/user/') ?
      { 'User-Agent': 'Mozilla/5.0 Pixmony', 'Referer': 'https://www.pixiv.net/' } : await this.headers(token);
    const req = http.createHttp();
    this.requests.add(req);
    try {
      const proxy = SettingsStore.shared.text('appApiProxyHost');
      const url = proxy ? plan.url.replace('https://app-api.pixiv.net/', 'https://' + proxy + '/') : plan.url;
      const response = await req.request(url, {
        method: plan.method === 'POST' ? http.RequestMethod.POST : http.RequestMethod.GET,
        header: headers, extraData: plan.body, expectDataType: http.HttpDataType.STRING,
        usingCache: false, usingProxy: SettingsStore.shared.proxy(), dnsOverHttps: SettingsStore.shared.text('dnsOverHttps') || undefined, connectTimeout: 15000, readTimeout: 30000,
        maxLimit: 8 * 1024 * 1024, maxRedirects: 0
      });
      if (response.responseCode === 401) throw new Error('SESSION_EXPIRED');
      if (response.responseCode < 200 || response.responseCode >= 300) throw new Error('HTTP_ERROR');
      return response.result as string;
    } finally { if (this.requests.delete(req)) req.destroy(); }
  }
  private plan(operation: string, args: RequestArgs): RequestPlan {
    return JSON.parse(core.dispatch(operation, JSON.stringify(args))) as RequestPlan;
  }
  private async refresh(token: string, generation: number): Promise<void> {
    const raw = await this.send(this.plan('refresh', { refreshToken: token }), '');
    await this.acceptSession(raw, generation);
  }
  private async acceptSession(raw: string, generation: number): Promise<void> {
    const session = JSON.parse(core.dispatch('decodeSession', raw)) as Session;
    if (generation !== this.generation) throw new Error('STALE');
    await Vault.save(session.refreshToken);
    if (generation !== this.generation) throw new Error('STALE');
    await AccountStore.shared.save(session);
    if (generation !== this.generation) throw new Error('STALE');
    this.session = session;
    this.savedToken = session.refreshToken;
    this.deadline = Date.now() + Math.max(0, session.expiresIn - 60) * 1000;
  }
  async loginWithCode(code: string, verifier: string): Promise<void> {
    if (this.authFlight) throw new Error('AUTH_BUSY');
    const generation = ++this.generation;
    this.authFlight = this.authorize(code, verifier, generation);
    try { await this.authFlight; } finally { this.authFlight = undefined; }
  }
  private async authorize(code: string, verifier: string, generation: number): Promise<void> {
    const raw = await this.send(this.plan('authorize', { code: code, verifier: verifier }), '');
    await this.acceptSession(raw, generation);
  }
  private async ensureSession(): Promise<void> {
    if (this.authFlight) { await this.authFlight; return; }
    if (this.session && Date.now() < this.deadline) return;
    if (!this.savedToken) throw new Error('LOGIN_REQUIRED');
    this.authFlight = this.refresh(this.savedToken, this.generation);
    try { await this.authFlight; } finally { this.authFlight = undefined; }
  }
  async logout(): Promise<void> {
    ++this.generation;
    this.requests.forEach((req: http.HttpRequest) => { req.destroy(); });
    this.requests.clear();
    if (this.authFlight) await this.authFlight.catch(() => {});
    await Vault.clear();
    this.session = undefined; this.savedToken = ''; this.deadline = 0; this.premium = undefined; this.bookmarks.clear(); this.bookmarkVisibility.clear(); this.follows.clear(); this.followFlights.clear();
  }
  private async call(operation: string, args: RequestArgs): Promise<string> {
    const generation = this.generation;
    await this.ensureSession();
    const actual: RequestArgs = {
      userId: args.userId ?? this.session?.userId, id: args.id, word: args.word, next: args.next,
      kind: args.kind, target: args.target, sort: args.sort, hideAi: args.hideAi,
      startDate: args.startDate, endDate: args.endDate, bookmarkTag: args.bookmarkTag, premium: args.premium,
      bookmarkMin: args.bookmarkMin, bookmarkMax: args.bookmarkMax, restrict: args.restrict, language: args.language,
      topicId: args.topicId, description: args.description, tags: args.tags, comment: args.comment,
      commentId: args.commentId, parentCommentId: args.parentCommentId, stampId: args.stampId
    };
    const plan = this.plan(operation, actual);
    let raw: string;
    try { raw = await this.send(plan, this.session?.accessToken ?? ''); }
    catch (error) {
      if ((error as Error).message !== 'SESSION_EXPIRED' || generation !== this.generation) throw error as Error;
      this.deadline = 0;
      await this.ensureSession();
      raw = await this.send(plan, this.session?.accessToken ?? '');
    }
    if (generation !== this.generation) throw new Error('STALE');
    if (operation !== 'novelText') {
      const response = JSON.parse(raw) as Record<string, Object>;
      if (response['error']) throw new Error('PIXIV_API_ERROR');
    }
    return raw;
  }
  async feed(operation: string, args: RequestArgs): Promise<FeedPage> {
    const raw = await this.call(operation, args);
    const page = JSON.parse(core.dispatch('decodeFeed', raw)) as FeedPage;
    page.items = page.items.filter((item: Artwork) => this.visibleArtwork(item));
    return page;
  }
  async searchFeed(operation: string, args: RequestArgs): Promise<FeedPage<SearchHit>> {
    const generation = this.generation;
    if (operation === 'search' && args.kind !== 'user' && args.sort === 'popular_desc') {
      if (this.premium === undefined) await this.profile();
      args.premium = this.premium ?? false;
    }
    if (generation !== this.generation) throw new Error('STALE');
    const raw = await this.call(operation, args);
    const page = JSON.parse(core.dispatch('decodeSearch', raw)) as FeedPage<SearchHit>;
    if (operation === 'search' && args.kind !== 'user' && args.sort === 'popular_desc' && !args.premium) {
      page.next = ''; page.singlePage = true;
    }
    page.items = page.items.filter((hit: SearchHit) => hit.artwork ? this.visibleArtwork(hit.artwork) && (SettingsStore.shared.text('searchContentType', 'all') === 'all' ||
      (SettingsStore.shared.text('searchContentType') === 'exclude_ugoira' ? hit.artwork.type !== 'ugoira' : hit.artwork.type === SettingsStore.shared.text('searchContentType'))) :
      hit.novel ? this.visibleNovel(hit.novel) && (!SettingsStore.shared.bool('searchSeriesOnly') || !!hit.novel.series?.id) : !this.blocked(hit.user?.id ?? ''));
    return page;
  }
  async searchPremium(): Promise<boolean> {
    if (this.premium === undefined) await this.profile();
    return this.premium ?? false;
  }
  async novelText(id: string): Promise<string> {
    const raw = await this.call('novelText', { id: id });
    return JSON.parse(core.dispatch('decodeNovelText', JSON.stringify({ html: raw }))) as string;
  }
  async suggestions(word: string): Promise<SearchSuggestion[]> {
    const raw = await this.call('autocomplete', { word: word });
    return JSON.parse(core.dispatch('decodeSuggestions', raw)) as SearchSuggestion[];
  }
  async artwork(id: string): Promise<Artwork> {
    const page = JSON.parse(core.dispatch('decodeFeed', await this.call('detail', { id: id }))) as FeedPage;
    const artwork = page.items.find((item: Artwork) => item.id === id);
    if (!artwork) throw new Error('ARTWORK_UNAVAILABLE');
    artwork.bookmarked = this.bookmarked(artwork);
    return artwork;
  }
  async bookmarkDetail(id: string): Promise<BookmarkDetail> {
    const detail = JSON.parse(core.dispatch('decodeDetailData', JSON.stringify({ kind: 'bookmarkDetail',
      response: JSON.parse(await this.call('bookmarkDetail', { id: id })) }))) as BookmarkDetail;
    this.bookmarkVisibility.set(id, detail.restrict); return detail;
  }
  async editBookmark(id: string, restrict: string, tags: string[]): Promise<void> {
    await this.call('bookmarkAdd', { id: id, restrict: restrict, tags: tags }); this.bookmarks.set(id, true); this.bookmarkVisibility.set(id, restrict);
  }
  async comments(operation: string, args: RequestArgs): Promise<FeedPage<ArtworkComment>> {
    const raw = await this.call(operation, args);
    return JSON.parse(core.dispatch('decodeDetailData', JSON.stringify({ kind: 'comments', response: JSON.parse(raw) }))) as FeedPage<ArtworkComment>;
  }
  async addComment(id: string, text: string, parent?: string, stamp?: number): Promise<ArtworkComment> {
    const raw = await this.call('commentAdd', { id: id, comment: text, parentCommentId: parent, stampId: stamp });
    return JSON.parse(core.dispatch('decodeDetailData', JSON.stringify({ kind: 'commentAdd', response: JSON.parse(raw) }))) as ArtworkComment;
  }
  async deleteComment(commentId: string): Promise<void> { await this.call('commentDelete', { commentId: commentId }); }
  async stickers(kind: string): Promise<CommentSticker[]> {
    return JSON.parse(core.dispatch('decodeDetailData', JSON.stringify({ kind: kind,
      response: JSON.parse(await this.call(kind, {})) }))) as CommentSticker[];
  }
  async mangaContext(id: string): Promise<MangaContext> {
    return JSON.parse(core.dispatch('decodeDetailData', JSON.stringify({ kind: 'mangaContext',
      response: JSON.parse(await this.call('mangaContext', { id: id })) }))) as MangaContext;
  }
  async bookmark(item: Artwork): Promise<void> {
    await this.call(item.bookmarked ? 'bookmarkDelete' : 'bookmarkAdd', { id: item.id, restrict: SettingsStore.shared.bool('defaultPrivateBookmark') ? 'private' : 'public' });
    this.bookmarks.set(item.id, !item.bookmarked); this.bookmarkVisibility.set(item.id, SettingsStore.shared.bool('defaultPrivateBookmark') ? 'private' : 'public');
  }
  privateBookmark(id: string): boolean { return this.bookmarkVisibility.get(id) === 'private'; }
  bookmarked(item: Artwork): boolean { return this.bookmarks.get(item.id) ?? item.bookmarked; }
  async searchOwner(): Promise<string> {
    const generation = this.generation;
    await this.ensureSession();
    if (generation !== this.generation) throw new Error('STALE');
    return this.session?.userId ?? '';
  }
  async trending(): Promise<TrendingTag[]> {
    const raw = await this.call('trending', {});
    return JSON.parse(core.dispatch('decodeTrending', raw)) as TrendingTag[];
  }
  followed(profile: UserProfile): boolean { return this.follows.get(profile.id) ?? profile.followed ?? false; }
  followingBusy(id: string): boolean { return this.followFlights.has(id); }
  follow(profile: UserProfile, restrict: string = 'public'): Promise<void> {
    const existing = this.followFlights.get(profile.id);
    if (existing) return existing;
    const followed = this.followed(profile);
    const request = this.call(followed ? 'unfollow' : 'follow', { userId: profile.id, restrict: restrict }).then(() => {
      this.follows.set(profile.id, !followed);
    }).finally(() => { if (this.followFlights.get(profile.id) === request) this.followFlights.delete(profile.id); });
    this.followFlights.set(profile.id, request);
    return request;
  }
  blocked(id: string): boolean { return this.users?.blocked(this.userId()).includes(id) ?? false; }
  async block(id: string, blocked: boolean): Promise<void> {
    await this.ensureSession();
    if (!this.users) throw new Error('NO_STORAGE');
    await this.users.block(this.userId(), id, blocked);
  }
  novelBookmarked(novel: Novel): boolean { return this.bookmarks.get('novel:' + novel.id) ?? novel.bookmarked ?? false; }
  async bookmarkNovel(novel: Novel): Promise<void> {
    const bookmarked = this.novelBookmarked(novel);
    await this.call(bookmarked ? 'novelBookmarkDelete' : 'novelBookmarkAdd', { id: novel.id, restrict: SettingsStore.shared.bool('defaultPrivateBookmark') ? 'private' : 'public' });
    this.bookmarks.set('novel:' + novel.id, !bookmarked);
  }
  async webProfile(profile: UserProfile, language: string): Promise<UserProfile> {
    const raw = await this.send(this.plan('webProfile', { userId: profile.id, language: language }), '');
    return JSON.parse(core.dispatch('decodeWebProfile', JSON.stringify({ profile: profile, response: JSON.parse(raw) }))) as UserProfile;
  }
  async cloudMutes(): Promise<CloudMuteList> { return JSON.parse(core.dispatch('decodeCloudMutes', await this.call('cloudMutes', {}))) as CloudMuteList; }
  async editCloudMute(kind: string, value: string, blocked: boolean): Promise<void> {
    const operation = (kind === 'users' ? 'muteUser' : 'muteTag') + (blocked ? 'Add' : 'Delete');
    await this.call(operation, kind === 'users' ? { userId: value } : { word: value });
  }
  async ugoira(id: string): Promise<UgoiraMetadata> { return JSON.parse(core.dispatch('decodeUgoira', await this.call('ugoira', { id: id }))) as UgoiraMetadata; }
  async reportTopics(): Promise<ReportTopic[]> {
    return JSON.parse(core.dispatch('decodeReportTopics', await this.call('reportTopics', {}))) as ReportTopic[];
  }
  async commentReportTopics(): Promise<ReportTopic[]> {
    return JSON.parse(core.dispatch('decodeReportTopics', await this.call('commentReportTopics', {}))) as ReportTopic[];
  }
  async reportComment(id: string, topicId: number, description: string): Promise<void> {
    await this.call('reportComment', { commentId: id, topicId: topicId, description: description });
  }
  async reportUser(id: string, topicId: number, description: string): Promise<void> {
    await this.call('reportUser', { userId: id, topicId: topicId, description: description });
  }
  async activateAccount(id: string): Promise<void> {
    const token = await Vault.readNamed('account-' + id);
    if (!token) throw new Error('ACCOUNT_NOT_FOUND');
    ++this.generation;
    this.requests.forEach((req: http.HttpRequest) => { req.destroy(); }); this.requests.clear();
    if (this.authFlight) await this.authFlight.catch(() => {});
    await Vault.save(token);
    this.session = undefined; this.savedToken = token; this.deadline = 0; this.premium = undefined;
    this.bookmarks.clear(); this.bookmarkVisibility.clear(); this.follows.clear(); this.followFlights.clear();
    await this.ensureSession();
  }
  async recordHistory(artwork?: Artwork, novel?: Novel): Promise<void> {
    const owner = this.userId();
    await HistoryStore.shared.record(owner, artwork, novel);
    if (!SettingsStore.shared.bool('historyEnabled', true) || !SettingsStore.shared.bool('historyCloudEnabled', true)) return;
    try {
      if (!await this.searchPremium() || owner !== this.userId()) return;
      await this.call(artwork ? 'historyAdd' : 'novelHistoryAdd', { id: artwork?.id ?? novel?.id ?? '' });
    } catch (_) {}
  }
  blockedEntries(kind: string): string[] { return this.users?.entries(this.userId(), kind) ?? []; }
  async setBlocked(kind: string, value: string, blocked: boolean): Promise<void> {
    await this.ensureSession(); await this.users?.setEntry(this.userId(), kind, value, blocked);
  }
  visibleArtwork(artwork: Artwork): boolean {
    return !this.blocked(artwork.userId) && !this.blockedEntries('artworks').includes(artwork.id) &&
      !artwork.tags.some((tag: string) => this.blockedEntries('tags').includes(tag)) &&
      (SettingsStore.shared.bool('isR18Enabled') || !artwork.xRestrict);
  }
  visibleNovel(novel: Novel): boolean {
    return !this.blocked(novel.userId) && !this.blockedEntries('novels').includes(novel.id) &&
      !novel.tags.some((tag: string) => this.blockedEntries('tags').includes(tag)) &&
      (SettingsStore.shared.bool('isR18Enabled') || !novel.xRestrict);
  }
  async profile(userId?: string): Promise<UserProfile> {
    const raw = await this.call('profile', { userId: userId });
    const profile = JSON.parse(core.dispatch('decodeProfile', raw)) as UserProfile;
    if (profile.id === this.session?.userId) this.premium = profile.premium;
    return profile;
  }
}
