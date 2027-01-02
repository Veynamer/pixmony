import { HdsNavDestination } from '@kit.UIDesignKit';
import { ArtworkComment, CommentRoute, CommentSticker } from '../model/Models';
import { ArtworkSource } from '../model/ArtworkSource';
import { FeedModel, FeedState } from '../model/FeedModel';
import { Client } from '../services/Client';
import { ArtworkShare } from '../services/ArtworkShare';
import { ArtworkImage } from './ArtworkImage';
import { CommentBody } from './CommentBody';
import { glassTitle } from './NativeStyle';

@Component
export struct ArtworkComments {
  route: CommentRoute = { artworkId: '' };
  onAuthor: (id: string, name: string) => void = () => {};
  onReplies: (route: CommentRoute) => void = () => {};
  onReport: (id: string) => void = () => {};
  @State private busy: boolean = false;
  @State private sending: boolean = false;
  @State private failed: boolean = false;
  @State private count: number = 0;
  @State private input: string = '';
  @State private reply: ArtworkComment | undefined = undefined;
  @State private stamps: CommentSticker[] = [];
  @State private emojis: CommentSticker[] = [];
  @State private stickerSheet: boolean = false;
  @State private stampMode: boolean = false;
  @State private stickerBusy: boolean = false;
  @State private stickerFailed: boolean = false;
  @State private hidden: string[] = [];
  private source: ArtworkSource<ArtworkComment> = new ArtworkSource<ArtworkComment>();
  private rows: ArtworkComment[] = [];
  private generation: number = 0;
  private model: FeedModel<ArtworkComment> = new FeedModel<ArtworkComment>((operation, args) => Client.shared.comments(operation, args),
    (state: FeedState<ArtworkComment>) => {
      this.busy = state.busy; this.failed = state.failed; this.count = state.items.length;
      if (this.rows !== state.items) { this.rows = state.items; this.source.replace(state.items); }
    });
  aboutToAppear(): void {
    this.hidden = Client.shared.blockedEntries('comments');
    this.model.reset(this.route.parent ? 'commentReplies' : 'comments', this.route.parent ? { commentId: this.route.parent.id } : { id: this.route.artworkId });
    this.model.activate(true); this.loadStickers();
  }
  aboutToDisappear(): void { ++this.generation; this.model.dispose(); }
  private async loadStickers(): Promise<void> {
    const generation = this.generation; this.stickerBusy = true; this.stickerFailed = false;
    try {
      const values = await Promise.all([Client.shared.stickers('stamps'), Client.shared.stickers('emojis')]);
      if (generation !== this.generation) return;
      this.stamps = values[0]; this.emojis = values[1];
    } catch (_) { if (generation === this.generation) this.stickerFailed = true; }
    finally { if (generation === this.generation) this.stickerBusy = false; }
  }
  private async send(stamp?: number): Promise<void> {
    if (this.sending || (!stamp && (!this.input.trim() || this.input.length > 140))) return;
    const generation = this.generation; this.sending = true;
    try {
      const comment = await Client.shared.addComment(this.route.artworkId, stamp ? '' : this.input,
        this.reply?.id ?? this.route.parent?.id, stamp);
      if (generation !== this.generation) return;
      this.model.prepend(comment); this.input = ''; this.reply = undefined; this.stickerSheet = false;
    } catch (_) { if (generation === this.generation) this.error(); }
    finally { if (generation === this.generation) this.sending = false; }
  }
  private error(): void { this.getUIContext().getPromptAction().showToast({ message: $r('app.string.request_failed') }); }
  private remove(comment: ArtworkComment): void {
    this.getUIContext().showAlertDialog({ title: $r('app.string.delete'), message: $r('app.string.confirm_to_delete_comment'),
      primaryButton: { value: $r('app.string.cancel'), action: () => {} },
      secondaryButton: { value: $r('app.string.delete'), action: () => { this.delete(comment); } } });
  }
  private async delete(comment: ArtworkComment): Promise<void> {
    if (this.sending) return;
    const generation = this.generation; this.sending = true;
    try {
      await Client.shared.deleteComment(comment.id);
      if (generation === this.generation) { this.model.remove(comment.id); if (this.reply?.id === comment.id) this.reply = undefined; }
    } catch (_) { if (generation === this.generation) this.error(); }
    finally { if (generation === this.generation) this.sending = false; }
  }
  private async block(comment: ArtworkComment): Promise<void> {
    const generation = this.generation;
    try { await Client.shared.setBlocked('comments', comment.id, !this.hidden.includes(comment.id)); if (generation === this.generation) this.hidden = Client.shared.blockedEntries('comments'); }
    catch (_) { if (generation === this.generation) this.error(); }
  }
  private async copy(text: string): Promise<void> { try { await ArtworkShare.copy(text); } catch (_) { this.error(); } }
  @Builder
  commentMenu(comment: ArtworkComment) {
    Menu() {
      MenuItem({ content: $r('app.string.copy_to_clipboard') }).onClick(() => { this.copy(comment.text); })
      MenuItem({ content: $r('app.string.reply') }).onClick(() => { this.reply = comment; })
      MenuItem({ content: this.hidden.includes(comment.id) ? $r('app.string.unblock_comment') : $r('app.string.block_comment') })
        .onClick(() => { this.block(comment); })
      MenuItem({ content: $r('app.string.report_comment') }).onClick(() => this.onReport(comment.id))
      if (comment.userId === Client.shared.userId()) {
        MenuItem({ content: $r('app.string.delete') }).onClick(() => this.remove(comment))
      }
    }
  }
  @Builder
  content(comment: ArtworkComment) {
    CommentBody({ value: comment.text, emojis: this.emojis })
    if (comment.stamp) { ArtworkImage({ src: comment.stamp }).width(100).height(100) }
  }
  @Builder
  comment(comment: ArtworkComment, isParent: boolean = false) {
    Row({ space: 12 }) {
      ArtworkImage({ src: comment.avatar }).width(40).height(40).borderRadius(20).clip(true)
        .onClick(() => this.onAuthor(comment.userId, comment.name))
      Column({ space: 8 }) {
        Row() {
          Text(comment.name).fontWeight(FontWeight.Medium).layoutWeight(1).maxLines(2).onClick(() => this.onAuthor(comment.userId, comment.name))
          if (!isParent) {
            Button({ type: ButtonType.Circle }) { SymbolGlyph($r('sys.symbol.more')).fontSize(20) }
              .width(32).height(32).backgroundColor(Color.Transparent)
              .bindMenu(this.commentMenu(comment))
          }
        }.width('100%')
        if (this.hidden.includes(comment.id)) {
          Button($r('app.string.unblock_comment')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => this.block(comment))
        } else {
          if (comment.parent) {
            Text(comment.parent.name + ': ' + comment.parent.text).maxLines(3).fontSize($r('sys.float.ohos_id_text_size_body2'))
              .fontColor($r('sys.color.ohos_id_color_text_secondary')).width('100%')
          }
          this.content(comment)
        }
        Row({ space: 12 }) {
          Text(comment.date.replace('T', ' ').substring(0, 16)).fontSize($r('sys.float.ohos_id_text_size_body2'))
            .fontColor($r('sys.color.ohos_id_color_text_secondary')).layoutWeight(1)
          if (!isParent) { Button($r('app.string.reply')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => { this.reply = comment; }) }
        }.width('100%')
        if (comment.hasReplies && !this.route.parent && !isParent) {
          Button($r('app.string.view_replies')).buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => this.onReplies({ artworkId: this.route.artworkId, parent: comment }))
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%').padding(16).alignItems(VerticalAlign.Top)
  }
  @Builder
  stickers() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Button($r('app.string.comment_emoji')).buttonStyle(!this.stampMode ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL).onClick(() => { this.stampMode = false; })
        Button($r('app.string.comment_stamp')).buttonStyle(this.stampMode ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL).onClick(() => { this.stampMode = true; })
      }.width('100%')
      if (this.stickerBusy) { LoadingProgress().width(32).height(32) }
      if (this.stickerFailed) { Button($r('app.string.retry')).onClick(() => this.loadStickers()) }
      Grid() {
        ForEach(this.stampMode ? this.stamps : this.emojis, (sticker: CommentSticker) => {
          GridItem() {
            ArtworkImage({ src: sticker.url }).aspectRatio(1).onClick(() => {
              if (this.stampMode) this.send(sticker.id);
              else if (this.input.length + sticker.slug.length + 2 <= 140) { this.input += '(' + sticker.slug + ')'; this.stickerSheet = false; }
            }).accessibilityText(sticker.slug || sticker.id.toString()).enabled(!this.sending)
          }
        }, (sticker: CommentSticker) => sticker.id.toString())
      }.columnsTemplate(this.stampMode ? '1fr 1fr 1fr 1fr' : '1fr 1fr 1fr 1fr 1fr 1fr').columnsGap(8).rowsGap(8).layoutWeight(1).cachedCount(1)
    }.width('100%').height('100%').padding(20)
  }
  build() {
    HdsNavDestination() {
      Column() {
        List() {
          if (this.route.parent) { ListItem() { this.comment(this.route.parent, true) } }
          LazyForEach(this.source, (comment: ArtworkComment) => {
            ListItem() { this.comment(comment) }
          }, (comment: ArtworkComment) => comment.id)
          if (this.busy) { ListItem() { LoadingProgress().width(32).height(32).margin(16) } }
          if (this.failed) { ListItem() { Button($r('app.string.retry')).onClick(() => this.model.retry()).margin(16) } }
          if (!this.busy && !this.failed && this.count === 0) { ListItem() { Text($r('app.string.no_comments')).padding(24).width('100%') } }
        }.width('100%').layoutWeight(1).cachedCount(2).clip(false)
          .onScrollIndex((_start: number, end: number) => this.model.visible(end - (this.route.parent ? 1 : 0)))
          .onReachEnd(() => this.model.visible(this.count - 1))
        Column({ space: 8 }) {
          if (this.reply) {
            Row() {
              Text(this.reply.name).layoutWeight(1).maxLines(1)
              Button($r('app.string.cancel')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => { this.reply = undefined; })
            }.width('100%')
          }
          TextArea({ text: this.input, placeholder: $r('app.string.add_comment') }).maxLength(140).height(72)
            .onChange((value: string) => { this.input = value; }).enabled(!this.sending)
          Row() {
            Button($r('app.string.comment_emoji')).buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => { this.stickerSheet = true; })
            Blank()
            Text(this.input.length.toString() + ' / 140').fontSize($r('sys.float.ohos_id_text_size_body2')).fontColor($r('sys.color.ohos_id_color_text_secondary'))
            Button($r('app.string.send')).enabled(!this.sending && !!this.input.trim()).onClick(() => this.send())
          }.width('100%')
        }.padding(12).width('100%').backgroundColor($r('sys.color.ohos_id_color_sub_background'))
      }.width('100%').height('100%')
        .bindSheet($$this.stickerSheet, this.stickers, { height: SheetSize.MEDIUM, showClose: true })
    }.titleBar(glassTitle(this.route.parent ? $r('app.string.reply') : $r('app.string.view_comments')))
      .onShown(() => this.model.activate(true)).onHidden(() => { this.model.activate(false); this.stickerSheet = false; })
  }
}
