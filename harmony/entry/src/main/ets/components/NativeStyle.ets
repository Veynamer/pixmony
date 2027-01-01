import { BlurStrategy, HdsNavigationTitleBarOptions, HdsTabsBackgroundStyle, HdsTabsFloatingStyle, ScrollEffectType, hdsMaterial } from '@kit.UIDesignKit';

export function glassTabs(barBottomMargin: number, gradientMask?: HdsTabsBackgroundStyle): HdsTabsFloatingStyle {
  return {
    barWidth: { smallWidth: 300, mediumWidth: 340, largeWidth: 360 },
    barBottomMargin: barBottomMargin,
    gradientMask: gradientMask,
    systemMaterialEffect: {
      materialType: hdsMaterial.MaterialType.ADAPTIVE,
      materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
    }
  };
}

export function glassTitle(title: ResourceStr): HdsNavigationTitleBarOptions {
  return {
    enableComponentSafeArea: true,
    content: { title: { mainTitle: title } },
    style: {
      blurStrategy: BlurStrategy.ENABLE,
      scrollEffectOpts: { enableScrollEffect: false, scrollEffectType: ScrollEffectType.GRADIENT_BLUR },
      originalStyle: {
        backgroundStyle: { backgroundColor: Color.Transparent, blurRadius: 24, maskExtraHeight: 0 },
        contentStyle: { menuStyle: { iconColor: $r('sys.color.ohos_id_color_text_primary') } }
      },
      scrollEffectStyle: {
        backgroundStyle: { backgroundColor: Color.Transparent, blurRadius: 24, maskExtraHeight: 0 },
        contentStyle: { menuStyle: { iconColor: $r('sys.color.ohos_id_color_text_primary') } }
      },
      systemMaterialEffect: {
        materialType: hdsMaterial.MaterialType.ADAPTIVE,
        materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
      }
    }
  };
}
