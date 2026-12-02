import { Theme } from '../common/Theme';

/** 小标签 chip：浅底 8fp 圆角。 */
@Component
export struct Chip {
  label: string = '';

  build() {
    Text(this.label)
      .fontSize(11)
      .fontColor(Theme.TEXT_SUB)
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .borderRadius(Theme.R_CHIP)
      .backgroundColor(Theme.FILL)
  }
}