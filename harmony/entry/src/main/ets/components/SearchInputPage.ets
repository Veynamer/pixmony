import { pasteboard } from '@kit.BasicServicesKit';
import { SettingsStore } from '../services/SettingsStore';
import { HdsNavDestination, HdsNavigationTitleBarOptions } from '@kit.UIDesignKit';
import { SearchRoute, SearchSuggestion } from '../model/Models';
import { completionToken, replaceCompletion, SearchInputModel } from '../model/SearchInputModel';
import { Client } from '../services/Client';
import { SearchStore } from '../services/SearchStore';
import { glassTitle } from './NativeStyle';
import { GlassIconButton } from './GlassIconButton';

@Component
export struct SearchInputPage {
  route: SearchRoute = { word: '', kind: 'illust', byId: false };
  onBack: () => void = () => {};
  onSearch: (route: SearchRoute) => void = () => {};
  @State private input: string = '';
  @State private kind: string = 'illust';
  @State private byId: boolean = false;
  @State private history: string[] = [];
  @State private suggestions: SearchSuggestion[] = [];
  @State private failed: boolean = false;
  @State private storageFailed: boolean = false;
  private controller: SearchController = new SearchController();
  private owner: string = '';
  private store?: SearchStore;
  private selectionStart: number = 0;
  private selectionEnd: number = 0;
  private shown: boolean = false;
  private generation: number = 0;
  private completion: SearchInputModel = new SearchInputModel((word: string) => Client.shared.suggestions(word),
    (items: SearchSuggestion[], failed: boolean) => { this.suggestions = items; this.failed = failed; });

  aboutToAppear(): void {
    this.input = this.route.word; this.kind = this.route.kind; this.byId = this.route.byId;
    this.selectionStart = this.input.length; this.selectionEnd = this.input.length;
    try {
      const context = this.getUIContext().getHostContext();
      if (context) this.store = SearchStore.open(context);
    } catch (_) { this.storageFailed = true; }
  }
  aboutToDisappear(): void { this.hide(); }
  private async show(): Promise<void> {
    this.shown = true;
    const generation = ++this.generation;
    this.getUIContext().getFocusController().requestFocus('pixmony-search-input');
    if (!this.input && SettingsStore.shared.bool('readClipboardOnSearch')) {
      try {
        const data = await pasteboard.getSystemPasteboard().getData();
        if (generation !== this.generation) return;
        const match = /^https:\/\/(?:www\.)?pixiv\.net\/(?:[a-z]{2}\/)?(artworks|users)\/(\d+)/.exec(data.getPrimaryText().trim());
        if (match) { this.input = match[2]; this.kind = match[1] === 'users' ? 'user' : 'illust'; this.byId = true; }
      } catch (_) {}
    }
    this.controller.caretPosition(this.input.length);
    this.updateSuggestions();
    try {
      const owner = await Client.shared.searchOwner();
      if (generation !== this.generation) return;
      this.owner = owner; this.readHistory();
    } catch (_) { if (generation === this.generation) this.failed = true; }
  }
  private hide(): void { this.shown = false; ++this.generation; this.controller.stopEditing(); this.completion.clear(); }
  private readHistory(): void {
    try { if (this.store && this.owner) this.history = this.store.load(this.owner, this.kind, this.byId).history; }
    catch (_) { this.storageFailed = true; }
  }
  private changeType(kind: string): void { this.kind = kind; this.readHistory(); this.updateSuggestions(); }
  private updateSuggestions(): void {
    if (!this.shown || this.byId || this.kind === 'user') { this.completion.clear(); return; }
    this.completion.update(completionToken(this.input, this.selectionStart, this.selectionEnd).word);
  }
  private remove(word: string): void {
    if (!this.store || !this.owner) return;
    try {
      const generation = this.generation;
      const write = this.store.removeHistory(this.owner, word, this.kind, this.byId);
      this.readHistory();
      write.catch(() => { if (generation === this.generation) this.storageFailed = true; });
    } catch (_) { this.storageFailed = true; }
  }
  private submit(word: string): void {
    const query = word.trim();
    if (!query || (this.byId && !/^\d{1,20}$/.test(query))) return;
    this.controller.stopEditing(); this.completion.clear();
    if (this.store && this.owner) {
      try {
        const generation = this.generation;
        const write = this.store.remember(this.owner, query, this.kind, this.byId);
        this.readHistory();
        write.catch(() => { if (generation === this.generation) this.storageFailed = true; });
      } catch (_) { this.storageFailed = true; }
    }
    this.onSearch({ word: query, kind: this.kind, byId: this.byId });
  }
  private header(): HdsNavigationTitleBarOptions {
    const options = glassTitle('');
    options.content = { title: { mainTitle: '' }, menu: { value: [] }, stackBuilder: () => { this.searchHeader(); } };
    return options;
  }
  @Builder
  searchHeader() {
    Row({ space: 8 }) {
      GlassIconButton({ glyph: $r('sys.symbol.arrow_left'), label: $r('app.string.go_back'), glass: false,
        buttonSize: 40, onAction: () => { this.hide(); this.onBack(); } })
      Search({ value: this.input, placeholder: $r('app.string.enter_keywords'), controller: this.controller })
        .id('pixmony-search-input').layoutWeight(1).height(48).maxLength(200).defaultFocus(true)
        .searchButton($r('app.string.search_tab')).borderRadius(24)
        .backgroundColor(Color.Transparent).backgroundBlurStyle(BlurStyle.COMPONENT_THICK)
        .onChange((value: string) => {
          this.input = value; this.selectionStart = value.length; this.selectionEnd = value.length; this.updateSuggestions();
        })
        .onTextSelectionChange((start: number, end: number) => {
          this.selectionStart = Math.min(start, end); this.selectionEnd = Math.max(start, end); this.updateSuggestions();
        })
        .onSubmit((value: string) => this.submit(value))
    }.width('100%').height('100%').padding({ left: 16, right: 16 })
  }
  @Builder
  typeButton(kind: string, label: Resource) {
    Button(label, { type: ButtonType.Capsule }).controlSize(ControlSize.SMALL)
      .buttonStyle(this.kind === kind ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
      .onClick(() => this.changeType(kind))
  }
  build() {
    HdsNavDestination() {
      List({ space: 4 }) {
        ListItem() {
          Column({ space: 12 }) {
            Scroll() {
              Row({ space: 8 }) {
                this.typeButton('illust', $r('app.string.illustrations'))
                this.typeButton('novel', $r('app.string.novels'))
                this.typeButton('user', $r('app.string.users'))
              }
            }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')
            Button($r('app.string.id_search'), { type: ButtonType.Capsule }).controlSize(ControlSize.SMALL)
              .buttonStyle(this.byId ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
              .onClick(() => { this.byId = !this.byId; this.readHistory(); this.updateSuggestions(); })
            Text(!this.input ? $r('app.string.search_history') : $r('app.string.find_for'))
              .fontSize($r('sys.float.ohos_id_text_size_headline6')).margin({ top: 8, bottom: 8 })
            if (this.byId && this.input && !/^\d{1,20}$/.test(this.input.trim())) {
              Text($r('app.string.id_search')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
            }
            if (this.failed) {
              Button($r('app.string.retry')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => this.show())
            }
            if (this.storageFailed) { Text($r('app.string.search_save_failed')) }
          }.width('100%').alignItems(HorizontalAlign.Start).padding({ bottom: 8 })
        }
        if (!this.input) {
          ForEach(this.history, (word: string) => {
            ListItem() {
              Row({ space: 8 }) {
                Button({ type: ButtonType.Normal }) {
                  Text(word).width('100%').textAlign(TextAlign.Start).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                    .fontColor($r('sys.color.ohos_id_color_text_primary'))
                }.backgroundColor(Color.Transparent).layoutWeight(1).onClick(() => this.submit(word))
                GlassIconButton({ glyph: $r('sys.symbol.xmark'), label: $r('app.string.delete'),
                  glass: false, buttonSize: 48, onAction: () => this.remove(word) })
              }.width('100%').padding(8).borderRadius(16).backgroundColor($r('sys.color.ohos_id_color_component_normal'))
            }
          }, (word: string) => word)
        } else {
          ForEach(this.suggestions, (tag: SearchSuggestion) => {
            ListItem() {
              Button({ type: ButtonType.Normal }) {
                Column({ space: 4 }) {
                  Text(tag.name).width('100%')
                  if (tag.translation) {
                    Text(tag.translation).width('100%').fontSize($r('sys.float.ohos_id_text_size_body2'))
                      .fontColor($r('sys.color.ohos_id_color_text_secondary'))
                  }
                }.alignItems(HorizontalAlign.Start).width('100%').padding(16)
              }.width('100%').borderRadius(16).onClick(() => {
                const query = replaceCompletion(this.input, this.selectionStart, this.selectionEnd, tag.name);
                this.input = query; this.submit(query);
              })
            }
          }, (tag: SearchSuggestion) => tag.name)
        }
      }.width('100%').height('100%').padding({ left: 16, right: 16, top: 16, bottom: 16 })
        .scrollBar(BarState.Off)
    }.titleBar(this.header()).hideBackButton(true)
      .onShown(() => this.show()).onHidden(() => this.hide())
  }
}
