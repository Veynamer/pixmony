import { SettingsStore } from '../services/SettingsStore';
import { Artwork } from '../model/Models';
import { ArtworkImage } from './ArtworkImage';

@Component
export struct ArtworkPage {
  @Prop artwork: Artwork;
  index: number = 0;
  onOpen: () => void = () => {};
  onActions: () => void = () => {};
  @State private ratio: number = 0;
  build() {
    ArtworkImage({ src: SettingsStore.shared.text('previewImageQuality', 'original') === 'original' ?
      (this.artwork.originalPages[this.index] || this.artwork.pages[this.index]) :
      SettingsStore.shared.text('previewImageQuality') === 'medium' ? (this.artwork.mediumPages?.[this.index] || this.artwork.pages[this.index]) : this.artwork.pages[this.index],
      large: true, original: SettingsStore.shared.text('previewImageQuality', 'original') === 'original' && !!this.artwork.originalPages[this.index],
      onSize: (width: number, height: number) => { if (width > 0 && height > 0) this.ratio = width / height; } })
      .width('100%').aspectRatio(this.ratio || (this.artwork.width > 0 && this.artwork.height > 0 ? this.artwork.width / this.artwork.height : 1))
      .accessibilityText($r('app.string.open_viewer')).focusable(true)
      .gesture(GestureGroup(GestureMode.Exclusive, LongPressGesture().onAction(this.onActions), TapGesture().onAction(this.onOpen)))
  }
}
