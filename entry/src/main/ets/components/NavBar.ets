import { Theme } from '../common/Theme';

/** 二级页顶部导航：返回 + 居中标题。 */
@Component
export struct NavBar {
  title: string = '';
  onBack: () => void = () => {};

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

      Column().width(36).height(36)
    }
    .width('100%')
    .height(52)
    .padding({ left: 8, right: 8 })
  }
}