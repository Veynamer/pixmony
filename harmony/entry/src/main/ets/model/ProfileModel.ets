import { UserProfile, SearchHit, RequestArgs, FeedPage } from './Models';

export interface ProfileSection { key: string; operation: string; args: RequestArgs; items: SearchHit[]; failed: boolean; }
export interface ProfileState { profile?: UserProfile; sections: ProfileSection[]; busy: boolean; failed: boolean; webBusy: boolean; }

// 主页只取首批预览；完整列表交给独立分页目的页，避免嵌套滚动。
export class ProfileModel {
  private fetchProfile: (id: string) => Promise<UserProfile>;
  private fetchPage: (operation: string, args: RequestArgs) => Promise<FeedPage<SearchHit>>;
  private fetchWeb: (profile: UserProfile, language: string) => Promise<UserProfile>;
  private changed: (state: ProfileState) => void;
  private state: ProfileState = { sections: [], busy: false, failed: false, webBusy: false };
  private generation: number = 0;
  private webGeneration: number = 0;
  private webLanguage: string = '';
  constructor(profile: (id: string) => Promise<UserProfile>, page: (operation: string, args: RequestArgs) => Promise<FeedPage<SearchHit>>,
    web: (profile: UserProfile, language: string) => Promise<UserProfile>, changed: (state: ProfileState) => void) {
    this.fetchProfile = profile; this.fetchPage = page; this.fetchWeb = web; this.changed = changed;
  }
  private emit(): void {
    this.changed({ profile: this.state.profile, sections: this.state.sections.map((section: ProfileSection): ProfileSection => {
      return { key: section.key, operation: section.operation, args: section.args, items: section.items, failed: section.failed };
    }), busy: this.state.busy,
      failed: this.state.failed, webBusy: this.state.webBusy });
  }
  dispose(): void { ++this.generation; ++this.webGeneration; }
  async load(id: string): Promise<void> {
    const generation = ++this.generation; ++this.webGeneration; this.webLanguage = '';
    this.state = { profile: this.state.profile?.id === id ? this.state.profile : undefined,
      sections: this.state.profile?.id === id ? this.state.sections : [], busy: true, failed: false, webBusy: false };
    this.emit();
    const sections: ProfileSection[] = [
      { key: 'illustrations', operation: 'user', args: { userId: id, kind: 'illust' }, items: [], failed: false },
      { key: 'manga', operation: 'user', args: { userId: id, kind: 'manga' }, items: [], failed: false },
      { key: 'novelBookmarks', operation: 'novelBookmarks', args: { userId: id }, items: [], failed: false },
      { key: 'bookmarks', operation: 'bookmarks', args: { userId: id }, items: [], failed: false }
    ];
    await Promise.all([
      this.fetchProfile(id).then((profile: UserProfile) => {
        if (generation === this.generation) { this.state.profile = profile; this.emit(); }
      }).catch(() => { if (generation === this.generation) this.state.failed = true; }),
      ...sections.map(async (section: ProfileSection) => {
        try { section.items = (await this.fetchPage(section.operation, section.args)).items; }
        catch (_) { section.failed = true; }
      })
    ]);
    if (generation !== this.generation) return;
    const novels: ProfileSection = { key: 'novels', operation: 'userNovels', args: { userId: id }, items: [], failed: false };
    this.state.sections = [sections[0], sections[1], novels, sections[3], sections[2]]; this.emit();
    try { novels.items = (await this.fetchPage(novels.operation, novels.args)).items; }
    catch (_) { novels.failed = true; }
    if (generation !== this.generation) return;
    this.state.sections = [sections[0], sections[1], novels, sections[3], sections[2]]; this.state.busy = false;
    this.emit();
  }
  async details(language: string): Promise<void> {
    const profile = this.state.profile;
    if (!profile || this.state.webBusy || this.webLanguage === language) return;
    const generation = ++this.webGeneration;
    this.state.webBusy = true; this.emit();
    try {
      const merged = await this.fetchWeb(profile, language);
      if (generation !== this.webGeneration) return;
      this.webLanguage = language;
      this.state.profile = merged;
    } catch (_) {
      // 保留 App 数据，关闭再打开详情时允许重试。
    }
    if (generation !== this.webGeneration) return;
    this.state.webBusy = false; this.emit();
  }
}
