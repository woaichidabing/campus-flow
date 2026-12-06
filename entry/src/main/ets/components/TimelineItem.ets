import { Theme } from '../common/Theme';
import { TradeStep, STEP_DONE, STEP_CURRENT } from '../model/Trade';

/**
 * 时间线节点（参考图第 7 屏）：绿点=已达成 / 蓝底白勾=当前态 / 灰圈=未达成。
 * 竖线颜色由本节点是否已达成决定：done 用校园绿，其余用分隔灰；最后一项不画线。
 */
@Component
export struct TimelineItem {
  @Prop step: TradeStep;
  @Prop last: boolean = false;

  build() {
    Row({ space: 12 }) {
      Column() {
        if (this.step.state === STEP_CURRENT) {
          Column() {
            SymbolGlyph($r('sys.symbol.checkmark'))
              .fontSize(12)
              .fontColor([Color.White])
              .renderingStrategy(SymbolRenderingStrategy.SINGLE)
          }
          .width(20)
          .height(20)
          .borderRadius(10)
          .backgroundColor(Theme.PRIMARY)
          .justifyContent(FlexAlign.Center)
        } else if (this.step.state === STEP_DONE) {
          Column() {
            Column()
              .width(8)
              .height(8)
              .borderRadius(4)
              .backgroundColor(Theme.GREEN)
          }
          .width(20)
          .height(20)
          .borderRadius(10)
          .backgroundColor(Theme.GREEN_LIGHT)
          .justifyContent(FlexAlign.Center)
        } else {
          Column() {
            Column()
              .width(8)
              .height(8)
              .borderRadius(4)
              .backgroundColor(Theme.TEXT_WEAK)
          }
          .width(20)
          .height(20)
          .borderRadius(10)
          .backgroundColor(Theme.FILL)
          .justifyContent(FlexAlign.Center)
        }

        if (!this.last) {
          Column()
            .width(2)
            .height(28)
            .margin({ top: 4 })
            .backgroundColor(this.step.state === STEP_DONE ? Theme.GREEN : Theme.DIVIDER)
        }
      }
      .width(20)
      .alignItems(HorizontalAlign.Center)

      Column({ space: 4 }) {
        Text(this.step.label)
          .fontSize(16)
          .fontWeight(this.step.state === STEP_CURRENT || this.step.state === STEP_DONE
            ? FontWeight.Medium : FontWeight.Regular)
          .fontColor(this.step.state === STEP_CURRENT || this.step.state === STEP_DONE
            ? Theme.TEXT_MAIN : Theme.TEXT_WEAK)
        if (this.step.time.length > 0) {
          Text(this.step.time)
            .fontSize(13)
            .fontColor(Theme.TEXT_SUB)
        }
        if (this.step.note.length > 0) {
          Text(this.step.note)
            .fontSize(13)
            .fontColor(Theme.TEXT_SUB)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .padding({ bottom: this.last ? 0 : 12 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }
}
