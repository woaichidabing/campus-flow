import { Theme } from '../common/Theme';

/** 胶囊主按钮：primary / green / light / outline / disabled 五种。 */
@Component
export struct PillButton {
  @Prop label: string = '';
  kind: string = 'primary';
  onTap: () => void = () => {};

  private bg(): ResourceColor {
    if (this.kind === 'green') {
      return Theme.GREEN;
    }
    if (this.kind === 'light') {
      return Theme.PRIMARY_LIGHT;
    }
    if (this.kind === 'outline') {
      return Theme.CARD;
    }
    if (this.kind === 'disabled') {
      return Theme.FILL;
    }
    return Theme.PRIMARY;
  }

  private fg(): ResourceColor {
    if (this.kind === 'light') {
      return Theme.PRIMARY;
    }
    if (this.kind === 'outline') {
      return Theme.TEXT_MAIN;
    }
    if (this.kind === 'disabled') {
      return Theme.TEXT_WEAK;
    }
    return Color.White;
  }

  build() {
    Text(this.label)
      .fontSize(16)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.fg())
      .textAlign(TextAlign.Center)
      .height(46)
      .width('100%')
      .borderRadius(23)
      .backgroundColor(this.bg())
      .border(this.kind === 'outline' ? { width: 1, color: Theme.DIVIDER } : { width: 0 })
      .onClick(() => {
        this.onTap();
      })
  }
}