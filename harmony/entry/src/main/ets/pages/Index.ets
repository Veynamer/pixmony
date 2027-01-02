import { HdsTabs, HdsNavigation, HdsNavDestination, HdsNavigationTitleMode, HdsNavigationTitleBarOptions } from '@kit.UIDesignKit';
import { SegmentButtonV2Items, SymbolGlyphModifier } from '@kit.ArkUI';
import { WebLogin } from '../components/WebLogin';
import { Artwork, Novel, SearchRoute, CollectionRoute, WorkSeries } from '../model/Models';
import { Feed } from '../components/Feed';
import { Account } from '../components/Account';
import { ArtworkPager } from '../components/ArtworkPager';
import { ArtworkNavigation, ArtworkRoute } from '../model/ArtworkNavigation';
import { ArtworkComments } from '../components/ArtworkComments';
import { CommentRoute } from '../model/Models';
import { UserPage, UserRoute } from '../components/UserPage';
import { SettingsPage } from '../components/SettingsPage';
import { SettingsDataPage } from '../components/SettingsDataPage';
import { SettingsStore } from '../services/SettingsStore';
import { Client } from '../services/Client';
import { AppData } from '../services/AppData';
import { HistoryStore } from '../services/HistoryStore';
import { About } from '../components/About';
import { glassTabs, glassTitle } from '../components/NativeStyle';
import { NativeTopTabs } from '../components/NativeTopTabs';
import { GlassIconButton } from '../components/GlassIconButton';
import { SearchPage } from '../components/SearchPage';
import { SearchInputPage } from '../components/SearchInputPage';
import { SearchResultsPage } from '../components/SearchResultsPage';
import { NovelPage } from '../components/NovelPage';
import { UserCollectionPage } from '../components/UserCollectionPage';
import { UserReportPage } from '../components/UserReportPage';
import { profileLink } from '../components/ProfileText';
import { common } from '@kit.AbilityKit';

const TAB_TRANSITION_MS: number = 260;

@Entry
@Component
struct Index {
  @StorageLink('downloadIntent') @Watch('openDownloadIntent') private downloadIntent: number = 0;
  @State private paths: NavPathStack = new NavPathStack();
  private illustrations: Scroller = new Scroller();
  private manga: Scroller = new Scroller();
  private ranking: Scroller = new Scroller();
  private following: Scroller = new Scroller();
  private account: ListScroller = new ListScroller();
  private sectionSwiper: SwiperController = new SwiperController();
  private sectionItems: SegmentButtonV2Items = new SegmentButtonV2Items([
    { text: $r('app.string.illustrations') }, { text: $r('app.string.manga') }
  ]);
  @State private selected: number = 0;
  @State private section: number = 0;
  @State private epoch: number = 0;
  @State private rootVisible: boolean = true;
  @State private titleBottom: number = 0;
  @State private sectionsBottom: number = 0;
  @State private contentTop: number = 0;
  @State private gridRevision: number = 0;
  @State private floatingNavigation: boolean = SettingsStore.shared.bool('liquidGlassNavigation', true);
  private settingsChanged: (keys: string[]) => void = (keys: string[]) => {
    if (keys.includes('liquidGlassNavigation')) this.floatingNavigation = SettingsStore.shared.bool('liquidGlassNavigation', true);
    if (keys.includes('isR18Enabled')) ++this.epoch;
    if (keys.includes('spanCountPortrait') || keys.includes('spanCountLandscape')) ++this.gridRevision;
  };
  aboutToAppear(): void { SettingsStore.shared.onChange(this.settingsChanged); this.openDownloadIntent(); }
  private openDownloadIntent(): void {
    if (!this.downloadIntent) return; this.downloadIntent = 0;
    this.paths.pushPath({ name: 'settingsData', param: 'downloads' });
  }
  aboutToDisappear(): void { SettingsStore.shared.offChange(this.settingsChanged); }
  private open(item: Artwork): void { this.paths.pushPath({ name: 'artwork', param: ArtworkNavigation.route(item) }); }
  private search(word: string): void {
    this.paths.pushPath({ name: 'searchResults', param: { word: word, kind: 'illust', byId: false } as SearchRoute });
  }
  private editSearch(route: SearchRoute): void {
    const names = this.paths.getAllPathName();
    if (names.length > 1 && names[names.length - 2] === 'searchInput') this.paths.pop();
    else this.paths.pushPath({ name: 'searchInput', param: route });
  }
  private user(id: string, name: string): void { this.paths.pushPath({ name: 'user', param: { id: id, name: name } as UserRoute }); }
  private series(series: WorkSeries): void {
    this.paths.pushPath({ name: 'userCollection', param: { operation: series.kind === 'novel' ? 'novelSeries' : 'mangaSeries',
      args: { id: series.id }, title: series.title } as CollectionRoute });
  }
  private async link(value: string): Promise<void> {
    const url = profileLink(value);
    if (!url) return;
    const local = /^https:\/\/(?:www\.)?pixiv\.net\/(?:[a-z]{2}\/)?(users|artworks|novels?)(?:\/|\/show\.php\?id=)(\d+)/.exec(url);
    if (local && local[1] === 'users') { this.user(local[2], ''); return; }
    if (local && local[1] !== 'users') {
      this.paths.pushPath({ name: 'searchResults', param: { word: local[2], kind: local[1] === 'artworks' ? 'illust' : 'novel', byId: true } as SearchRoute }); return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try { await context.startAbility({ action: 'ohos.want.action.viewData', uri: url, entities: ['entity.system.browsable'] }); }
    catch (_) { this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
  }
  private async settingAction(action: string): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      if (action === 'addAccount') { this.paths.pushPath({ name: 'login' }); return; }
      if (action === 'switchAccount') { this.paths.pushPath({ name: 'settingsData', param: 'accounts' }); return; }
      if (action === 'exportToken') { await AppData.exportToken(context); return; }
      if (action === 'exportData') { await AppData.exportBackup(context); return; }
      if (action === 'importData') {
        const backup = await AppData.readBackup(context); if (!backup) return;
        this.getUIContext().showAlertDialog({ title: $r('app.string.import_data'), message: $r('app.string.settings_restore_confirm'),
          primaryButton: { value: $r('app.string.cancel'), action: () => {} },
          secondaryButton: { value: $r('app.string.confirm'), action: () => {
            AppData.restore(backup).then(() => { ++this.epoch; }).catch(() => this.settingFailed());
          } } }); return;
      }
      if (action === 'clearHistory' || action === 'logout' || action === 'clearCache') {
        this.getUIContext().showAlertDialog({ title: action === 'logout' ? $r('app.string.sign_out') : $r('app.string.clear'),
          message: action === 'logout' ? $r('app.string.sign_out_confirm') : $r('app.string.settings_clear_confirm'),
          primaryButton: { value: $r('app.string.cancel'), action: () => {} },
          secondaryButton: { value: $r('app.string.confirm'), action: () => { this.confirmedSettingAction(action); } } }); return;
      }
      this.paths.pushPath({ name: 'settingsData', param: action });
    } catch (_) { this.settingFailed(); }
  }
  private settingFailed(): void { this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
  private async confirmedSettingAction(action: string): Promise<void> {
    try {
      if (action === 'clearHistory') await HistoryStore.shared.replace(Client.shared.userId(), []);
      else if (action === 'logout') { await Client.shared.logout(); this.paths.clear(); }
      else if (action === 'clearCache') {
        const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
        await AppData.clearCache(context);
      }
      ++this.epoch;
    } catch (_) { this.settingFailed(); }
  }
  private switchSection(index: number): void {
    if (index === this.section) { return; }
    this.section = index;
    this.sectionSwiper.changeIndex(index, true);
  }
  private header(): HdsNavigationTitleBarOptions {
    const options = glassTitle($r('app.string.app_name'));
    options.enableComponentSafeArea = false;
    if (this.selected === 3) {
      options.content = { title: { mainTitle: '' }, menu: { value: [] }, stackBuilder: () => { this.searchHeader(); } };
      return options;
    }
    options.content = {
      title: { mainTitle: $r('app.string.app_name') },
      stackBuilder: () => { this.measureTitle(); },
      menu: { value: [{ content: { icon: new SymbolGlyphModifier($r('sys.symbol.magnifyingglass'))
        .fontColor([$r('sys.color.ohos_id_color_text_primary')]),
        label: $r('app.string.search_tab'), action: () => { this.selected = 3; } } }] }
    };
    if (this.selected === 0) {
      options.content.bottomBuilder = { builder: () => { this.sectionTabs(); }, height: 48 };
    }
    return options;
  }
  private headerGap(): number {
    const bottom = this.selected === 0 ? Math.max(this.titleBottom, this.sectionsBottom) : this.titleBottom;
    return Math.max(0, bottom - this.contentTop);
  }
  @Builder
  measureTitle() {
    Column() {}.width('100%').height('100%').hitTestBehavior(HitTestMode.None)
      .onAreaChange((_old: Area, area: Area) => { this.titleBottom = Number(area.globalPosition.y) + Number(area.height); })
  }
  @Builder
  searchHeader() {
    Row() {
      Button({ type: ButtonType.Capsule }) {
        Row({ space: 8 }) {
          SymbolGlyph($r('sys.symbol.magnifyingglass')).fontSize(20).fontColor([$r('sys.color.ohos_id_color_text_secondary')])
          Text($r('app.string.enter_keywords')).layoutWeight(1).fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }.width('100%').padding({ left: 16, right: 16 })
      }.width('100%').height(48).backgroundColor(Color.Transparent).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
        .onClick(() => this.paths.pushPath({ name: 'searchInput', param: { word: '', kind: 'illust', byId: false } as SearchRoute }))
    }.width('100%').height('100%').padding({ left: 16, right: 16 })
      .onAreaChange((_old: Area, area: Area) => { this.titleBottom = Number(area.globalPosition.y) + Number(area.height); })
  }
  @Builder
  sectionTabs() {
    Column() {
      NativeTopTabs({ items: this.sectionItems, selected: this.section,
        onSelect: (index: number) => { this.switchSection(index); } })
    }.width('100%').height(48)
      .onAreaChange((_old: Area, area: Area) => { this.sectionsBottom = Number(area.globalPosition.y) + Number(area.height); })
  }
  @Builder
  destination(name: string, param?: Object) {
    if (name === 'login') {
      WebLogin({ onComplete: () => { this.paths.pop(); ++this.epoch; } })
    } else if (name === 'settings') {
      SettingsPage({ section: param as string || '', onNavigate: (section: string) => this.paths.pushPath({ name: 'settings', param: section }),
        onAction: (action: string) => { this.settingAction(action); } })
    } else if (name === 'settingsData') {
      SettingsDataPage({ mode: param as string, onOpen: (item: Artwork) => this.open(item),
        onNovel: (novel: Novel) => this.paths.pushPath({ name: 'novel', param: novel }),
        onLogin: () => this.paths.pushPath({ name: 'login' }), onChanged: () => { ++this.epoch; } })
    } else if (name === 'artwork') {
      ArtworkPager({ route: param as ArtworkRoute, onBookmarkChanged: () => { AppStorage.setOrCreate('artworkRevision', Date.now()); },
        onBack: () => this.paths.pop(), onHome: () => { this.paths.clear(); this.selected = 0; },
        onAuthor: (id: string, author: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: author } as UserRoute }),
        onTag: (tag: string) => this.search(tag),
        onOpen: (item: Artwork) => this.open(item), onSeries: (series: WorkSeries) => this.series(series),
        onComments: (id: string) => this.paths.pushPath({ name: 'comments', param: { artworkId: id } as CommentRoute }),
        onLink: (url: string) => this.link(url) })
    } else if (name === 'comments') {
      ArtworkComments({ route: param as CommentRoute, onAuthor: (id: string, name: string) => this.user(id, name),
        onReplies: (route: CommentRoute) => this.paths.pushPath({ name: 'comments', param: route }),
        onReport: (id: string) => this.paths.pushPath({ name: 'commentReport', param: id }) })
    } else if (name === 'commentReport') {
      UserReportPage({ commentId: param as string, onComplete: () => this.paths.pop() })
    } else if (name === 'user') {
      UserPage({ route: param as UserRoute, epoch: this.epoch, onOpen: (item: Artwork) => this.open(item),
        onBack: () => this.paths.pop(), onNovel: (novel: Novel) => this.paths.pushPath({ name: 'novel', param: novel }),
        onCollection: (route: CollectionRoute) => this.paths.pushPath({ name: 'userCollection', param: route }),
        onSeries: (series: WorkSeries) => this.series(series), onReport: (id: string) => this.paths.pushPath({ name: 'userReport', param: id }),
        onLink: (url: string) => this.link(url), onChanged: () => { ++this.epoch; } })
    } else if (name === 'userCollection') {
      UserCollectionPage({ route: param as CollectionRoute, epoch: this.epoch, onOpen: (item: Artwork) => this.open(item),
        onUser: (id: string, name: string) => this.user(id, name), onNovel: (novel: Novel) => this.paths.pushPath({ name: 'novel', param: novel }),
        onSeries: (series: WorkSeries) => this.series(series) })
    } else if (name === 'userReport') {
      UserReportPage({ userId: param as string, onComplete: () => this.paths.pop() })
    } else if (name === 'bookmarks') {
      HdsNavDestination() {
        Feed({ gridRevision: this.gridRevision, operation: 'bookmarks', epoch: this.epoch, bottomInset: 16, onOpen: (item: Artwork) => this.open(item) })
      }.titleBar(glassTitle($r('app.string.bookmarks')))
    } else if (name === 'related') {
      HdsNavDestination() {
        Feed({ gridRevision: this.gridRevision, operation: 'related', artworkId: param as string, epoch: this.epoch, bottomInset: 16,
          onOpen: (item: Artwork) => this.open(item) })
      }.titleBar(glassTitle($r('app.string.related_works')))
    } else if (name === 'searchInput') {
      SearchInputPage({ route: param as SearchRoute, onBack: () => this.paths.pop(),
        onSearch: (route: SearchRoute) => this.paths.pushPath({ name: 'searchResults', param: route }) })
    } else if (name === 'searchResults') {
      SearchResultsPage({ route: param as SearchRoute, epoch: this.epoch, onBack: () => this.paths.pop(),
        onEdit: (route: SearchRoute) => this.editSearch(route), onOpen: (item: Artwork) => this.open(item),
        onUser: (id: string, name: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: name } as UserRoute }),
        onNovel: (novel: Novel) => this.paths.pushPath({ name: 'novel', param: novel }) })
    } else if (name === 'novel') { NovelPage({ novel: param as Novel }) }
    else if (name === 'about') { About() }
  }
  build() {
    HdsNavigation(this.paths) {
      Stack({ alignContent: Alignment.BottomEnd }) {
        HdsTabs({ barPosition: BarPosition.End, index: this.selected }) {
          TabContent() {
            Swiper(this.sectionSwiper) {
              Feed({ gridRevision: this.gridRevision, operation: 'recommended', scroller: this.illustrations, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 0 && this.section === 0,
                onOpen: (item: Artwork) => this.open(item) })
              Feed({ gridRevision: this.gridRevision, operation: 'manga', scroller: this.manga, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 0 && this.section === 1,
                onOpen: (item: Artwork) => this.open(item) })
            }.index(0).loop(false).indicator(false).cachedCount(1)
              .duration(TAB_TRANSITION_MS).curve(Curve.EaseInOut)
              .onAnimationStart((_index: number, targetIndex: number) => { this.section = targetIndex; })
              .onChange((index: number) => { this.section = index; })
              .width('100%').height('100%').clip(false)
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.house')) }, $r('app.string.home_tab')))
          TabContent() {
            Feed({ gridRevision: this.gridRevision, operation: 'ranking', scroller: this.ranking, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 1,
              onOpen: (item: Artwork) => this.open(item) })
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.ranking')) }, $r('app.string.ranking')))
          TabContent() {
            Feed({ gridRevision: this.gridRevision, operation: 'following', scroller: this.following, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 2,
              onOpen: (item: Artwork) => this.open(item) })
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.heart')) }, $r('app.string.new_tab')))
          TabContent() {
            SearchPage({ epoch: this.epoch, active: this.selected === 3 && this.rootVisible,
              topInset: this.headerGap() + 16, onSearch: (word: string) => this.search(word) })
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.magnifyingglass')) }, $r('app.string.search_tab')))
          TabContent() {
            Account({ scroller: this.account, topInset: this.headerGap() + 16, epoch: this.epoch, active: this.selected === 4,
              onProfile: (id: string, name: string) => this.paths.pushPath({ name: 'user', param: { id: id, name: name } as UserRoute }),
              onBookmarks: () => this.paths.pushPath({ name: 'bookmarks' }), onFollowing: () => { this.selected = 2; },
              onFollowList: () => this.paths.pushPath({ name: 'userCollection', param: { operation: 'userFollowing',
                args: { userId: Client.shared.userId() }, title: $r('app.string.following') } as CollectionRoute }),
              onSettings: () => this.paths.pushPath({ name: 'settings', param: '' }),
              onAbout: () => this.paths.pushPath({ name: 'about' }), onWebLogin: () => this.paths.pushPath({ name: 'login' }),
              onChanged: () => {
                this.paths.clear(); ++this.epoch;
              } })
          }.clip(false).tabBar(BottomTabBarStyle.of({ normal: new SymbolGlyphModifier($r('sys.symbol.person')) }, $r('app.string.account')))
        }.barOverlap(true).vertical(false).animationDuration(TAB_TRANSITION_MS)
          .barFloatingStyle(this.floatingNavigation ? glassTabs(8) : undefined)
          .onChange((index: number) => { this.selected = index; }).width('100%').height('100%').clip(false)
        if (this.selected === 0) {
          GlassIconButton({ glyph: $r('sys.symbol.bookmark'), label: $r('app.string.bookmarks'), buttonSize: 56,
            onAction: () => this.paths.pushPath({ name: 'bookmarks' }) }).margin({ right: 16, bottom: 104 })
        }
      }.width('100%').height('100%')
        .onAreaChange((_old: Area, area: Area) => { this.contentTop = Number(area.globalPosition.y); })
    }.titleBar(this.header()).titleMode(HdsNavigationTitleMode.MINI).hideBackButton(true)
      .mode(NavigationMode.Auto).navDestination(this.destination).onNavBarStateChange((visible: boolean) => { this.rootVisible = visible; })
      .width('100%').height('100%').backgroundColor(this.selected === 4 ?
        $r('sys.color.ohos_id_color_sub_background') : $r('sys.color.ohos_id_color_background'))
  }
}
