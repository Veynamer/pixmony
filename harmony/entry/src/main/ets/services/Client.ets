import core from 'libpixmony.so';
import { http } from '@kit.NetworkKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { Artwork, FeedPage, UserProfile, Session, RequestArgs, RequestPlan, TrendingTag, SearchHit, SearchSuggestion } from '../model/Models';
import { Vault } from './Vault';

export class Client {
  static readonly shared: Client = new Client();
  private session?: Session;
  private savedToken: string = '';
  private deadline: number = 0;
  private generation: number = 0;
  private authFlight?: Promise<void>;
  private premium?: boolean;
  private bookmarks: Map<string, boolean> = new Map();
  private requests: Set<http.HttpRequest> = new Set();

  async init(_context: common.UIAbilityContext): Promise<void> {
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
    const headers = await this.headers(token);
    const req = http.createHttp();
    this.requests.add(req);
    try {
      const response = await req.request(plan.url, {
        method: plan.method === 'POST' ? http.RequestMethod.POST : http.RequestMethod.GET,
        header: headers, extraData: plan.body, expectDataType: http.HttpDataType.STRING,
        usingCache: false, connectTimeout: 15000, readTimeout: 30000,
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
    this.session = undefined; this.savedToken = ''; this.deadline = 0; this.premium = undefined; this.bookmarks.clear();
  }
  private async call(operation: string, args: RequestArgs): Promise<string> {
    const generation = this.generation;
    await this.ensureSession();
    const actual: RequestArgs = {
      userId: args.userId ?? this.session?.userId, id: args.id, word: args.word, next: args.next,
      kind: args.kind, target: args.target, sort: args.sort, hideAi: args.hideAi,
      startDate: args.startDate, endDate: args.endDate, bookmarkTag: args.bookmarkTag, premium: args.premium,
      bookmarkMin: args.bookmarkMin, bookmarkMax: args.bookmarkMax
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
    return raw;
  }
  async feed(operation: string, args: RequestArgs): Promise<FeedPage> {
    const raw = await this.call(operation, args);
    return JSON.parse(core.dispatch('decodeFeed', raw)) as FeedPage;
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
  async bookmark(item: Artwork): Promise<void> {
    await this.call(item.bookmarked ? 'bookmarkDelete' : 'bookmarkAdd', { id: item.id });
    this.bookmarks.set(item.id, !item.bookmarked);
  }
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
  async profile(userId?: string): Promise<UserProfile> {
    const raw = await this.call('profile', { userId: userId });
    const profile = JSON.parse(core.dispatch('decodeProfile', raw)) as UserProfile;
    if (profile.id === this.session?.userId) this.premium = profile.premium;
    return profile;
  }
}
