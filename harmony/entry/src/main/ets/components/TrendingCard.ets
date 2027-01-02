import { TrendingTag } from '../model/Models';
import { ArtworkImage } from './ArtworkImage';

@Component
export struct TrendingCard {
  tag: TrendingTag = { name: '', translation: '', preview: '' };
  @Prop saved: boolean = false;
  onSearch: (word: string) => void = () => {};
  onSave: (word: string) => void = () => {};

  build() {
    Button({ type: ButtonType.Normal }) {
      Stack({ alignContent: Alignment.BottomStart }) {
        ArtworkImage({ src: this.tag.preview })
        Column() {}.width('100%').height('70%').linearGradient({ angle: 180,
          colors: [[Color.Transparent, 0], ['#D9000000', 1]] }).hitTestBehavior(HitTestMode.None)
        Column({ space: 2 }) {
          Text('#' + this.tag.name).fontSize(14).fontWeight(FontWeight.Medium).fontColor(Color.White)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          if (this.tag.translation) {
            Text(this.tag.translation).fontSize(12).fontColor(Color.White)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          }
        }.width('100%').padding({ left: 10, right: 10, bottom: 8 }).alignItems(HorizontalAlign.Start)
      }.width('100%').height('100%')
    }.width('100%').height('100%').padding(0).borderRadius(16).clip(true)
      .accessibilityText('#' + this.tag.name).onClick(() => this.onSearch(this.tag.name))
      .bindContextMenu(this.tagMenu, ResponseType.LongPress)
  }
  @Builder
  tagMenu() {
    Menu() {
      MenuItem({ content: this.saved ? $r('app.string.remove_tag') : $r('app.string.save_tag') })
        .onClick(() => this.onSave(this.tag.name))
    }
  }
}
