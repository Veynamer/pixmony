import { HdsNavigationTitleBarOptions, hdsMaterial } from '@kit.UIDesignKit';

export function glassTitle(title: ResourceStr): HdsNavigationTitleBarOptions {
  return {
    content: { title: { mainTitle: title } },
    style: {
      systemMaterialEffect: {
        materialType: hdsMaterial.MaterialType.ADAPTIVE,
        materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
      }
    }
  };
}
