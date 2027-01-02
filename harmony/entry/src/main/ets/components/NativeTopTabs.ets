import { ColorMetrics, LengthMetrics, SegmentButtonV2Items, TabSegmentButtonV2 } from '@kit.ArkUI';

@ComponentV2
export struct NativeTopTabs {
  @Param items: SegmentButtonV2Items = new SegmentButtonV2Items([]);
  @Param selected: number = 0;
  @Event onSelect: (index: number) => void = () => {};

  build() {
    Column() {
      TabSegmentButtonV2({
        items: this.items,
        selectedIndex: this.selected,
        $selectedIndex: (index: number) => { this.onSelect(index); },
        buttonBackgroundColor: ColorMetrics.resourceColor(Color.Transparent),
        buttonBackgroundBlurStyle: BlurStyle.COMPONENT_REGULAR,
        buttonMinHeight: LengthMetrics.vp(40),
        buttonPadding: LengthMetrics.vp(4),
        buttonBorderRadius: LengthMetrics.vp(24),
        itemMinHeight: LengthMetrics.vp(32),
        itemBorderRadius: LengthMetrics.vp(20),
        itemFontSize: LengthMetrics.resource($r('sys.float.ohos_id_text_size_body1')),
        itemSelectedFontSize: LengthMetrics.resource($r('sys.float.ohos_id_text_size_body1'))
      })
    }.width('100%').height(48).padding({ left: 16, right: 16 }).justifyContent(FlexAlign.Center)
  }
}
