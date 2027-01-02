import { ArtworkNavigation } from '../model/ArtworkNavigation';
import { LengthMetrics } from '@kit.ArkUI';
import { Artwork, Novel, SearchHit, CollectionRoute, WorkSeries } from '../model/Models';
import { ProfileSection } from '../model/ProfileModel';
import { ArtworkCard } from './ArtworkCard';
import { NovelPreviewCard } from './NovelPreviewCard';

export function profileSectionTitle(key: string): ResourceStr {
  if (key === 'illustrations') return $r('app.string.illustration_works');
  if (key === 'manga') return $r('app.string.manga');
  if (key === 'novels') return $r('app.string.novels');
  if (key === 'bookmarks') return $r('app.string.illust_and_manga_liked');
  return $r('app.string.novel_collection');
}

@Component
export struct ProfileWorks {
  @Prop section: ProfileSection;
  @Prop epoch: number = 0;
  @Prop total: number = 0;
  onOpen: (item: Artwork) => void = () => {};
  onNovel: (novel: Novel) => void = () => {};
  onAll: (route: CollectionRoute) => void = () => {};
  onSeries: (series: WorkSeries) => void = () => {};
  @State private columns: number = 3;
  @State private cardWidth: number = 96;
  private novels(): boolean { return this.section.key === 'novels' || this.section.key === 'novelBookmarks'; }
  private preview(): SearchHit[] { return this.section.items.slice(0, this.novels() ? 3 : this.columns * 2); }
  build() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Text(profileSectionTitle(this.section.key)).layoutWeight(1).fontWeight(FontWeight.Medium)
        Button(this.section.key === 'illustrations' ? $r('app.string.works_count', this.total) : $r('app.string.view_all'))
          .buttonStyle(ButtonStyleMode.TEXTUAL).onClick(() => this.onAll({ operation: this.section.operation,
            args: this.section.args, title: profileSectionTitle(this.section.key) }))
      }.width('100%')
      if (this.novels()) {
        ForEach(this.preview(), (hit: SearchHit) => {
          if (hit.novel) {
            NovelPreviewCard({ novel: hit.novel, epoch: this.epoch, showAuthor: this.section.key === 'novelBookmarks',
              onOpen: this.onNovel, onSeries: this.onSeries })
          }
        }, (hit: SearchHit) => hit.id)
      } else {
        Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
          ForEach(this.preview(), (hit: SearchHit) => {
            if (hit.artwork) {
              ArtworkCard({ item: hit.artwork, compact: true, epoch: this.epoch, cardWidth: this.cardWidth, onOpen: (item: Artwork) => { ArtworkNavigation.stage(this.section.items.filter((hit: SearchHit) => !!hit.artwork).map((hit: SearchHit) => hit.artwork as Artwork)); this.onOpen(item); } })
            }
          }, (hit: SearchHit) => hit.id)
        }.width('100%')
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
      .onAreaChange((_old: Area, area: Area) => {
        const width = Number(area.width);
        this.columns = Math.max(1, Math.floor((width + 8) / 104));
        this.cardWidth = Math.max(1, (width - (this.columns - 1) * 8) / this.columns);
      })
  }
}
