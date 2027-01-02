import { Artwork } from '../model/Models';
import { ArtworkImage } from './ArtworkImage';

@Component
export struct DownloadSheet {
  @Prop artwork: Artwork;
  onDownload: (pages: number[]) => void = () => {};
  @State private selection: number[] = [];
  @State private columns: string = '1fr 1fr 1fr';
  private all(): number[] {
    const indices: number[] = [];
    for (let i = 0; i < this.artwork.pageCount; ++i) if (this.artwork.originalPages[i]) indices.push(i);
    return indices;
  }
  private toggle(index: number): void {
    this.selection = this.selection.includes(index) ? this.selection.filter((value: number) => value !== index) : [...this.selection, index];
  }
  build() {
    Column({ space: 12 }) {
      Row() {
        Column({ space: 4 }) {
          Text($r('app.string.artwork_download_pages')).fontSize($r('sys.float.ohos_id_text_size_headline6')).fontWeight(FontWeight.Bold)
          Text(this.selection.length.toString() + ' / ' + this.all().length.toString())
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Button(this.selection.length === this.all().length ? $r('app.string.artwork_download_clear_selection') : $r('app.string.select_all'))
          .buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => { this.selection = this.selection.length === this.all().length ? [] : this.all(); })
      }.width('100%')
      Grid() {
        ForEach(this.all(), (index: number) => {
          GridItem() {
            Column({ space: 4 }) {
              Stack({ alignContent: Alignment.TopEnd }) {
                ArtworkImage({ src: this.artwork.pages[index] ?? this.artwork.preview }).aspectRatio(1).borderRadius(12).clip(true)
                Checkbox().select(this.selection.includes(index)).onChange((value: boolean) => {
                  if (value !== this.selection.includes(index)) this.toggle(index);
                }).hitTestBehavior(HitTestMode.None).margin(6)
              }.width('100%').onClick(() => this.toggle(index))
              Text((index + 1).toString()).fontSize($r('sys.float.ohos_id_text_size_body2'))
            }.width('100%')
          }
        }, (index: number) => index.toString())
      }.columnsTemplate(this.columns).columnsGap(8).rowsGap(12).layoutWeight(1)
      Button($r('app.string.artwork_download_all_originals')).width('100%').buttonStyle(ButtonStyleMode.NORMAL)
        .onClick(() => this.onDownload(this.all()))
      Button($r('app.string.artwork_download_selected')).width('100%').enabled(this.selection.length > 0)
        .onClick(() => this.onDownload(this.selection))
    }.padding(20).width('100%').height('100%').onAreaChange((_old: Area, area: Area) => {
      this.columns = '1fr '.repeat(Math.max(3, Math.min(6, Math.floor(Number(area.width) / 100)))).trim();
    })
  }
}
