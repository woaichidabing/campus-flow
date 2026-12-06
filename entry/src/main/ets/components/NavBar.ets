import { Theme } from '../common/Theme';

/** 二级页顶部导航：返回 + 居中标题 + 可选右侧文字按钮（默认空，不影响既有页面）。 */
@Component
export struct NavBar {
  title: string = '';
  onBack: () => void = () => {};
  /** 右侧按钮文案；空串表示不显示。必须用 @Prop：父组件状态变化（如未读清零）时要同步隐藏按钮 */
  @Prop rightText: string = '';
  onRight: () => void = () => {};

  build() {
    Row() {
      Stack() {
        SymbolGlyph($r('sys.symbol.chevron_left'))
          .fontSize(20)
          .fontColor([Theme.TEXT_MAIN])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
      .width(36)
      .height(36)
      .onClick(() => {
        this.onBack();
      })

      Text(this.title)
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT_MAIN)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)

      if (this.rightText.length > 0) {
        Text(this.rightText)
          .fontSize(13)
          .fontColor(Theme.PRIMARY)
          .width(64)
          .height(36)
          .textAlign(TextAlign.End)
          .onClick(() => {
            this.onRight();
          })
      } else {
        Column().width(36).height(36)
      }
    }
    .width('100%')
    .height(52)
    .padding({ left: 8, right: 8 })
  }
}
