import { Theme } from '../common/Theme';

/** 表单行：左标签 + 右值/箭头。 */
@Component
export struct FormRow {
  label: string = '';
  @Prop value: string = '';
  placeholder: string = '请选择';
  onTap: () => void = () => {};

  build() {
    Row() {
      Text(this.label)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT_MAIN)
      Blank()
      Text(this.value.length > 0 ? this.value : this.placeholder)
        .fontSize(14)
        .fontColor(this.value.length > 0 ? Theme.TEXT_MAIN : Theme.TEXT_WEAK)
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(14)
        .fontColor([Theme.TEXT_WEAK])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
        .margin({ left: 4 })
    }
    .width('100%')
    .height(52)
    .onClick(() => {
      this.onTap();
    })
  }
}