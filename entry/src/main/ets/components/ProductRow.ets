import { Theme } from '../common/Theme';
import { Listing } from '../model/Listing';

/** 单列横向商品行 —— 视觉基准第 6 屏：缩略图 + 标题 + 橙红价格 + 右侧心形。 */
@Component
export struct ProductRow {
  @Prop item: Listing;
  @Prop fav: boolean = true;
  /** 是否显示右侧心形；「我的发布」等非收藏场景传 false。 */
  @Prop showFav: boolean = true;
  onTap: () => void = () => {};
  onFav: () => void = () => {};

  build() {
    Row({ space: 12 }) {
      if (this.item.images.length > 0) {
        Image(this.item.images[0])
          .width(64)
          .height(64)
          .borderRadius(Theme.R_CARD)
          .objectFit(ImageFit.Cover)
      } else {
        Column() {
          SymbolGlyph($r('sys.symbol.bag_fill'))
            .fontSize(22)
            .fontColor([Theme.TEXT_WEAK])
            .renderingStrategy(SymbolRenderingStrategy.SINGLE)
        }
        .width(64)
        .height(64)
        .borderRadius(Theme.R_CARD)
        .backgroundColor(Theme.FILL)
        .justifyContent(FlexAlign.Center)
      }

      Column({ space: 6 }) {
        Text(this.item.title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT_MAIN)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text('¥' + this.item.price)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.PRICE_RED)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.showFav) {
        SymbolGlyph(this.fav ? $r('sys.symbol.heart_fill') : $r('sys.symbol.heart'))
          .fontSize(20)
          .fontColor([Theme.FAV_RED])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
          .width(32)
          .height(32)
          .onClick(() => {
            this.onFav();
          })
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(Theme.CARD)
    .borderRadius(Theme.R_CARD)
    .onClick(() => {
      this.onTap();
    })
  }
}
