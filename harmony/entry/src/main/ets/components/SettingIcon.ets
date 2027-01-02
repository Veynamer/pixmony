@Component
export struct SettingIcon {
  section: string = '';
  private symbol: Resource = $r('sys.symbol.gearshape_fill');
  private tint: ResourceColor = $r('app.color.settings_icon_blue');
  aboutToAppear(): void {
    if (this.section === 'language') this.symbol = $r('sys.symbol.translate');
    else if (this.section === 'appearance') this.symbol = $r('sys.symbol.paintpalette_fill');
    else if (this.section === 'network') this.symbol = $r('sys.symbol.wifi');
    else if (this.section === 'browsing') this.symbol = $r('sys.symbol.eye');
    else if (this.section === 'search') this.symbol = $r('sys.symbol.magnifyingglass');
    else if (this.section === 'history') this.symbol = $r('sys.symbol.clock_fill');
    else if (this.section === 'privacy') this.symbol = $r('sys.symbol.lock_fill');
    else if (this.section === 'block') this.symbol = $r('sys.symbol.checkmark_shield_fill');
    else if (this.section === 'reader') this.symbol = $r('sys.symbol.book_open_fill');
    else if (this.section === 'ai') this.symbol = $r('sys.symbol.translate');
    else if (this.section === 'download') this.symbol = $r('sys.symbol.arrow_down');
    else if (this.section === 'data') this.symbol = $r('sys.symbol.externaldrive_fill');
    else if (this.section === 'accounts') this.symbol = $r('sys.symbol.person_2_fill');
    else if (this.section === 'exportToken') this.symbol = $r('sys.symbol.key_fill');
    else if (this.section === 'bookmarks') this.symbol = $r('sys.symbol.bookmark_fill');
    else if (this.section === 'following') this.symbol = $r('sys.symbol.person_2_fill');
    else if (this.section === 'works') this.symbol = $r('sys.symbol.ohos_photo');
    else if (this.section === 'about') this.symbol = $r('sys.symbol.info_circle_fill');
    if (this.section === 'appearance' || this.section === 'history' || this.section === 'reader' || this.section === 'exportToken') {
      this.tint = $r('app.color.settings_icon_orange');
    } else if (this.section === 'browsing' || this.section === 'data') this.tint = $r('app.color.settings_icon_green');
    else if (this.section === 'ai' || this.section === 'accounts' || this.section === 'bookmarks') this.tint = $r('app.color.settings_icon_purple');
    else if (this.section === 'following') this.tint = $r('app.color.settings_icon_green');
    else if (this.section === 'works') this.tint = $r('app.color.settings_icon_orange');
    else if (this.section === 'block') this.tint = $r('app.color.settings_icon_red');
  }
  build() {
    Stack() {
      SymbolGlyph(this.symbol).fontSize(20).fontColor([Color.White])
    }.width(32).height(32).borderRadius(16).backgroundColor(this.tint).renderGroup(true).accessibilityLevel('no')
  }
}
