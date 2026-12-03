import { Theme } from '../common/Theme';

/** 小标签 chip：浅底 8fp 圆角；可选选中态（浅蓝底+主色字）与点击。 */
@Component
export struct Chip {
  @Prop label: string = '';
  @Prop selected: boolean = false;
  onTap: () => void = () => {};

  build() {
    Text(this.label)
      .fontSize(11)
      .fontColor(this.selected ? Theme.PRIMARY : Theme.TEXT_SUB)
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .borderRadius(Theme.R_CHIP)
      .backgroundColor(this.selected ? Theme.PRIMARY_LIGHT : Theme.FILL)
      .onClick(() => {
        this.onTap();
      })
  }
}