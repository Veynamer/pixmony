import { SearchFilter } from '../model/Models';

@Component
export struct SearchFilterSheet {
  @Prop @Watch('sync') filter: SearchFilter;
  @Prop section: string = 'filter';
  @Prop novel: boolean = false;
  @Prop premium: boolean = false;
  onApply: (filter: SearchFilter) => void = () => {};
  @State private target: number = 0;
  @State private sort: number = 0;
  @State private showAi: boolean = false;
  @State private start: string = '';
  @State private end: string = '';
  @State private dateField: string = 'start';
  @State private bookmark: string = '';
  @State private selectedRange: number = -1;
  private targets: string[] = ['partial_match_for_tags', 'exact_match_for_tags', 'title_and_caption'];
  private sorts: string[] = ['date_desc', 'date_asc', 'popular_desc', 'popular_male_desc', 'popular_female_desc'];
  private bookmarks: string[] = ['100', '250', '500', '1000', '5000', '7500', '10000', '20000', '30000', '50000'];
  private minimums: number[] = [10, 30, 50, 100, 300, 500, 1000, 5000, 10000, 50000];
  private maximums: number[] = [29, 49, 99, 299, 499, 999, 4999, 9999, 49999];
  aboutToAppear(): void { this.sync(); }
  private sync(): void {
    this.target = Math.max(0, this.targets.indexOf(this.filter.target));
    this.sort = Math.max(0, this.sorts.indexOf(this.filter.sort));
    this.showAi = !this.filter.hideAi; this.start = this.filter.startDate; this.end = this.filter.endDate; this.bookmark = this.filter.bookmarkTag;
    this.selectedRange = this.minimums.indexOf(this.filter.bookmarkMin ?? -1);
  }
  private title(): Resource {
    return this.section === 'date' ? $r('app.string.date_range') : this.section === 'bookmarks' ?
      $r('app.string.bookmark_range') : $r('app.string.filter');
  }
  private selectedDate(): Date {
    const value = this.dateField === 'start' ? this.start : this.end;
    return value ? new Date(value + 'T12:00:00') : new Date();
  }
  private date(value: Date): string {
    return value.getFullYear().toString().padStart(4, '0') + '-' + (value.getMonth() + 1).toString().padStart(2, '0') + '-' + value.getDate().toString().padStart(2, '0');
  }
  private apply(): void {
    this.onApply({ target: this.targets[this.target], sort: this.sorts[this.sort], hideAi: !this.showAi,
      startDate: this.start, endDate: this.end, bookmarkTag: this.premium ? '' : this.bookmark,
      bookmarkMin: this.premium && this.selectedRange >= 0 ? this.minimums[this.selectedRange] : undefined,
      bookmarkMax: this.premium && this.selectedRange >= 0 && this.selectedRange < this.maximums.length ? this.maximums[this.selectedRange] : undefined });
  }
  @Builder
  dates() {
    Row({ space: 8 }) {
      Button(this.start || $r('app.string.start_date')).layoutWeight(1)
        .buttonStyle(this.dateField === 'start' ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
        .onClick(() => { this.dateField = 'start'; if (!this.start) this.start = this.date(new Date()); })
      Button(this.end || $r('app.string.end_date')).layoutWeight(1)
        .buttonStyle(this.dateField === 'end' ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
        .onClick(() => { this.dateField = 'end'; if (!this.end) this.end = this.date(new Date()); })
    }.width('100%')
    DatePicker({ start: new Date('2007-01-01T12:00:00'), end: new Date(), selected: this.selectedDate() })
      .width('100%').onDateChange((value: Date) => {
        if (this.dateField === 'start') this.start = this.date(value); else this.end = this.date(value);
      })
    if (this.start && this.end && this.start > this.end) { Text($r('app.string.date_range')).fontColor($r('sys.color.ohos_id_color_text_secondary')) }
    Button($r('app.string.label_default')).buttonStyle(ButtonStyleMode.TEXTUAL)
      .onClick(() => { this.start = ''; this.end = ''; })
  }
  @Builder
  ranges() {
    List({ space: 4 }) {
      ListItem() {
        Button($r('app.string.label_default')).width('100%')
          .buttonStyle((this.premium ? this.selectedRange < 0 : !this.bookmark) ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
          .onClick(() => { this.bookmark = ''; this.selectedRange = -1; })
      }
      if (this.premium) {
        ForEach(this.minimums, (minimum: number, index: number) => {
          ListItem() {
            Button(index < this.maximums.length ? minimum.toString() + '–' + this.maximums[index].toString() : '≥' + minimum.toString())
              .width('100%').buttonStyle(this.selectedRange === index ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
              .onClick(() => { this.selectedRange = index; })
          }
        }, (minimum: number) => minimum.toString())
      } else {
      ForEach(this.bookmarks, (count: string) => {
        ListItem() {
          Button(count + ' users入り').width('100%')
            .buttonStyle(this.bookmark === count + ' users入り' ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
            .onClick(() => { this.bookmark = count + ' users入り'; })
        }
      }, (count: string) => count)
      }
    }.width('100%').layoutWeight(1)
  }
  @Builder
  options() {
    Select([{ value: $r('app.string.tags_partially_match') }, { value: $r('app.string.tags_exact_match') },
      { value: $r('app.string.title_and_description') }]).selected(this.target)
      .value(this.target === 0 ? $r('app.string.tags_partially_match') : this.target === 1 ?
        $r('app.string.tags_exact_match') : $r('app.string.title_and_description'))
      .width('100%').onSelect((index: number) => { this.target = index; })
    if (this.novel) {
      Select([{ value: $r('app.string.date_desc') }, { value: $r('app.string.date_asc') }, { value: $r('app.string.popular_desc') }])
        .selected(this.sort).value(this.sort === 0 ? $r('app.string.date_desc') : this.sort === 1 ? $r('app.string.date_asc') : $r('app.string.popular_desc'))
        .width('100%').onSelect((index: number) => { this.sort = index; })
    } else {
      Select([{ value: $r('app.string.date_desc') }, { value: $r('app.string.date_asc') }, { value: $r('app.string.popular_desc') },
        { value: $r('app.string.popular_male') }, { value: $r('app.string.popular_female') }]).selected(this.sort)
        .value(this.sort === 0 ? $r('app.string.date_desc') : this.sort === 1 ? $r('app.string.date_asc') : this.sort === 2 ?
          $r('app.string.popular_desc') : this.sort === 3 ? $r('app.string.popular_male') : $r('app.string.popular_female'))
        .width('100%').onSelect((index: number) => { this.sort = index; })
    }
    Row() {
      Text($r('app.string.ai_generate')).layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: this.showAi }).onChange((value: boolean) => { this.showAi = value; })
    }.width('100%').padding({ top: 12, bottom: 12 })
  }
  build() {
    Column({ space: 16 }) {
      Text(this.title()).fontSize($r('sys.float.ohos_id_text_size_headline6')).width('100%')
      if (this.section === 'date') { this.dates(); Blank() }
      else if (this.section === 'bookmarks') { this.ranges() }
      else { this.options(); Blank() }
      Button($r('app.string.apply')).width('100%').enabled(!this.start || !this.end || this.start <= this.end).onClick(() => this.apply())
    }.width('100%').height('100%').padding(24).alignItems(HorizontalAlign.Start)
  }
}
