import { Theme } from '../common/Theme';
import { Listing } from '../model/Listing';
import { ProductCard } from './ProductCard';
import { PillButton } from './PillButton';
import { filterByCategory } from '../service/Query';
import { CATEGORY_ALL, CATEGORY_TABS } from '../data/Categories';

/**
 * 分类 tab：品类 chips + 双列商品列表 + 空态。
 * 参考图未画分类屏，按 10-UI设计基准.md 建议复用首页商品卡。
 */
@Component
export struct CategoryTab {
  @Prop listings: Listing[] = [];
  onOpen: (id: string) => void = () => {};
  onPublish: () => void = () => {};
  @State categoryFilter: string = CATEGORY_ALL;

  private filtered(): Listing[] {
    return filterByCategory(this.listings, this.categoryFilter);
  }

  @Builder
  chip(label: string) {
    Text(label)
      .fontSize(13)
      .fontColor(this.categoryFilter === label ? Color.White : Theme.TEXT_SUB)
      .padding({ left: 14, right: 14, top: 7, bottom: 7 })
      .borderRadius(Theme.R_CHIP)
      .backgroundColor(this.categoryFilter === label ? Theme.PRIMARY : Theme.FILL)
      .onClick(() => {
        this.categoryFilter = label;
      })
  }

  build() {
    Scroll() {
      Column({ space: 12 }) {
        Row() {
          Text('分类')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT_MAIN)
          Blank()
          Text(this.filtered().length + ' 件在售')
            .fontSize(12)
            .fontColor(Theme.TEXT_WEAK)
        }
        .width('100%')

        Scroll() {
          Row({ space: 8 }) {
            ForEach(CATEGORY_TABS, (label: string) => {
              this.chip(label)
            }, (label: string) => label)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .align(Alignment.Start)

        if (this.filtered().length > 0) {
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
            ForEach(this.filtered(), (item: Listing) => {
              Column() {
                ProductCard({ item: item, onTap: () => { this.onOpen(item.id); } })
              }
              .width('48%')
              .margin({ bottom: 10 })
            }, (item: Listing) => item.id)
          }
          .width('100%')
        } else {
          Column({ space: 10 }) {
            SymbolGlyph($r('sys.symbol.bag_fill'))
              .fontSize(40)
              .fontColor([Theme.TEXT_WEAK])
              .renderingStrategy(SymbolRenderingStrategy.SINGLE)
            Text('该分类暂无商品')
              .fontSize(13)
              .fontColor(Theme.TEXT_SUB)
            Column() {
              PillButton({ label: '去发布', kind: 'primary', onTap: () => { this.onPublish(); } })
            }
            .width(140)
            .margin({ top: 6 })
          }
          .width('100%')
          .padding({ top: 60, bottom: 60 })
          .justifyContent(FlexAlign.Center)
        }
      }
      .width('100%')
      .padding({ left: Theme.PAGE_GAP, right: Theme.PAGE_GAP, top: 12, bottom: 96 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
    .edgeEffect(EdgeEffect.Spring)
  }
}