import { CommentSticker } from '../model/Models';
import { commentParts, CommentPart } from '../model/CommentText';

@Component
export struct CommentBody {
  @Prop value: string = '';
  @Prop emojis: CommentSticker[] = [];
  build() {
    Text() {
      ForEach(commentParts(this.value, this.emojis), (part: CommentPart) => {
        if (part.url) { ImageSpan(part.url).width(24).height(24).objectFit(ImageFit.Contain).verticalAlign(ImageSpanAlignment.CENTER) }
        else { Span(part.text) }
      }, (part: CommentPart) => part.offset.toString())
    }.width('100%').copyOption(CopyOptions.InApp).accessibilityText(this.value)
  }
}
