import { LengthMetrics } from '@kit.ArkUI';
import { Artwork } from '../model/Models';
import { Client } from '../services/Client';
import { SettingsStore } from '../services/SettingsStore';

@Component
export struct BookmarkEditor {
  @Prop artwork: Artwork;
  onSaved: (restrict: string) => void = () => {};
  @State private tags: string[] = [];
  @State private suggestions: string[] = [];
  @State private privateBookmark: boolean = SettingsStore.shared.bool('defaultPrivateBookmark');
  @State private input: string = '';
  @State private loading: boolean = true;
  @State private failed: boolean = false;
  @State private saving: boolean = false;
  private generation: number = 0;
  aboutToAppear(): void { this.load(); }
  aboutToDisappear(): void { ++this.generation; }
  private async load(): Promise<void> {
    const generation = ++this.generation; this.loading = true; this.failed = false;
    try {
      const detail = await Client.shared.bookmarkDetail(this.artwork.id);
      if (generation !== this.generation) return;
      this.tags = detail.tags; this.suggestions = Array.from(new Set([...detail.suggestions, ...this.artwork.tags]));
      if (detail.bookmarked) this.privateBookmark = detail.restrict === 'private';
    } catch (_) { if (generation === this.generation) this.failed = true; }
    finally { if (generation === this.generation) this.loading = false; }
  }
  private toggle(tag: string): void {
    if (this.tags.includes(tag)) this.tags = this.tags.filter((value: string) => value !== tag);
    else if (this.tags.length < 10) this.tags = [...this.tags, tag];
  }
  private add(): void {
    const tag = this.input.trim(); if (!tag || this.tags.length >= 10) return;
    if (!this.suggestions.includes(tag)) this.suggestions = [...this.suggestions, tag];
    if (!this.tags.includes(tag)) this.tags = [...this.tags, tag]; this.input = '';
  }
  private async save(): Promise<void> {
    if (this.loading || this.failed || this.saving) return;
    const generation = this.generation; this.saving = true;
    const restrict = this.privateBookmark ? 'private' : 'public';
    try {
      await Client.shared.editBookmark(this.artwork.id, restrict, this.tags);
      if (generation === this.generation) this.onSaved(restrict);
    } catch (_) { if (generation === this.generation) this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
    finally { if (generation === this.generation) this.saving = false; }
  }
  build() {
    Column({ space: 16 }) {
      Text($r('app.string.edit_bookmark')).fontSize($r('sys.float.ohos_id_text_size_headline6')).fontWeight(FontWeight.Bold).width('100%')
      if (this.loading) { LoadingProgress().width(32).height(32) }
      else if (this.failed) { Button($r('app.string.retry')).onClick(() => this.load()) }
      else {
        Row() {
          Text($r('app.string.word_private')).layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.privateBookmark }).onChange((value: boolean) => { this.privateBookmark = value; })
        }.width('100%')
        Row({ space: 8 }) {
          TextInput({ text: this.input, placeholder: $r('app.string.bookmark_tags') }).layoutWeight(1).maxLength(100)
            .onChange((value: string) => { this.input = value; }).onSubmit(() => this.add())
          Button($r('app.string.add')).enabled(this.tags.length < 10 && !!this.input.trim()).onClick(() => this.add())
        }.width('100%')
        Scroll() {
          Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
            ForEach(this.suggestions, (tag: string) => {
              Button(tag, { type: ButtonType.Capsule, controlSize: ControlSize.SMALL })
                .buttonStyle(this.tags.includes(tag) ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
                .onClick(() => this.toggle(tag)).accessibilityChecked(this.tags.includes(tag))
            }, (tag: string) => tag)
          }.width('100%')
        }.layoutWeight(1).width('100%')
        Text(this.tags.length.toString() + ' / 10').fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%')
        Button($r('app.string.confirm')).width('100%').enabled(!this.saving).onClick(() => this.save())
      }
    }.padding(20).width('100%').height('100%')
  }
}
