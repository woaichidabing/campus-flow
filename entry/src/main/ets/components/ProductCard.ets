import { Theme } from '../common/Theme';
import { Listing } from '../model/Listing';

/**
 * 双列商品卡（首页推荐位）：上图 + 名称 + 红色价格。
 * 参考图：白卡 12fp 圆角，图片铺满顶部，极淡阴影。
 */
@Component
export struct ProductCard {
  item: Listing | null = null;
  onTap: () => void = () => {};

  build() {
    Column() {
      if (this.item) {
        if (this.item.images.length > 0) {
          Image(this.item.images[0])
            .width('100%')
            .aspectRatio(1.36)
            .objectFit(ImageFit.Cover)
        } else {
          Stack() {
            Column()
              .width('100%')
              .aspectRatio(1.36)
              .backgroundColor(Theme.FILL)
            SymbolGlyph($r('sys.symbol.bag_fill'))
              .fontSize(30)
              .fontColor([Theme.TEXT_WEAK])
              .renderingStrategy(SymbolRenderingStrategy.SINGLE)
          }
          .width('100%')
          .aspectRatio(1.36)
        }
        Column({ space: 4 }) {
          Text(this.item.title)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TEXT_MAIN)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('¥' + this.item.price)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.PRICE_RED)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding({ left: 10, right: 10, top: 8, bottom: 10 })
      }
    }
    .width('100%')
    .backgroundColor(Theme.CARD)
    .borderRadius(Theme.R_CARD)
    .clip(true)
    .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })
    .onClick(() => {
      this.onTap();
    })
  }
}