import { Theme } from '../common/Theme';
import { Trade, TradeStep, TRADE_ALL, TRADE_ONGOING, TRADE_DONE } from '../model/Trade';
import { AppStore } from '../service/AppStore';
import { filterTrades } from '../service/Query';
import { seedImagesOf } from '../data/SeedData';
import { NavBar } from '../components/NavBar';
import { TimelineItem } from '../components/TimelineItem';

const TABS: string[] = [TRADE_ALL, TRADE_ONGOING, TRADE_DONE];

/** 交易管理 —— 视觉基准第 7 屏：三 tab + 竖向时间线 + 底部交易商品卡。 */
@Component
export struct TradePage {
  pathStack: NavPathStack = new NavPathStack();
  @State tab: number = 0;
  @State trades: Trade[] = [];

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    this.trades = filterTrades(AppStore.get().listTrades(), TABS[this.tab]);
  }

  private openDetail(id: string): void {
    AppStorage.setOrCreate('detailId', id);
    this.pathStack.pushPath({ name: 'detail' });
  }

  // 无参 builder 读 this.tab：带值参数的 @Builder 不随 @State 刷新
  @Builder
  emptyBlock() {
    Column({ space: 12 }) {
      SymbolGlyph($r('sys.symbol.doc_text'))
        .fontSize(40)
        .fontColor([Theme.TEXT_WEAK])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      Text(this.tab === 0 ? '还没有任何交易' : (this.tab === 1 ? '还没有进行中的交易' : '还没有已完成的交易'))
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT_MAIN)
      Text(this.tab === 0 ? '发布闲置后，买家联系你会在这里生成交易'
        : (this.tab === 1 ? '买家联系你后会出现在这里' : '完成面交后交易会归档到这里'))
        .fontSize(12)
        .fontColor(Theme.TEXT_SUB)
      Column() {
        Text('去逛闲置')
          .fontSize(15)
          .fontColor(Theme.PRIMARY)
      }
      .width(200)
      .height(44)
      .margin({ top: 8 })
      .borderRadius(22)
      .backgroundColor(Theme.PRIMARY_LIGHT)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        // 首页是 Navigation 根（不在栈内），popToIndex(0) 无效；用共享标记通知 Index 切回首页
        AppStorage.setOrCreate('jumpHomeTick', Date.now());
        this.pathStack.pop();
      })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  tradeCard(t: Trade) {
    Column({ space: 12 }) {
      // 时间线
      Column() {
        ForEach(t.steps, (s: TradeStep, index: number) => {
          TimelineItem({ step: s, last: index === t.steps.length - 1 })
        }, (s: TradeStep, index: number) => t.id + '-' + index.toString())
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 16 })
      .backgroundColor(Theme.CARD)
      .borderRadius(16)

      // 交易商品卡
      Row({ space: 12 }) {
        if (seedImagesOf(t.listingId).length > 0) {
          Image(seedImagesOf(t.listingId)[0])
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
          Text(t.title)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TEXT_MAIN)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('¥' + t.price)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.PRICE_RED)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(Theme.CARD)
      .borderRadius(16)
      .onClick(() => {
        this.openDetail(t.listingId);
      })
    }
    .width('100%')
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '交易管理', onBack: () => { this.pathStack.pop(); } })

        // tab 选中态内联读 this.tab：带值参数的 @Builder 不随 @State 刷新
        Row() {
          Column({ space: 6 }) {
            Text('全部')
              .fontSize(15)
              .fontWeight(this.tab === 0 ? FontWeight.Medium : FontWeight.Regular)
              .fontColor(this.tab === 0 ? Theme.PRIMARY : Theme.TEXT_SUB)
            Column()
              .width(28)
              .height(2)
              .borderRadius(1)
              .backgroundColor(this.tab === 0 ? Theme.PRIMARY : Color.Transparent)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .onClick(() => {
            this.tab = 0;
            this.reload();
          })

          Column({ space: 6 }) {
            Text('进行中')
              .fontSize(15)
              .fontWeight(this.tab === 1 ? FontWeight.Medium : FontWeight.Regular)
              .fontColor(this.tab === 1 ? Theme.PRIMARY : Theme.TEXT_SUB)
            Column()
              .width(28)
              .height(2)
              .borderRadius(1)
              .backgroundColor(this.tab === 1 ? Theme.PRIMARY : Color.Transparent)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .onClick(() => {
            this.tab = 1;
            this.reload();
          })

          Column({ space: 6 }) {
            Text('已完成')
              .fontSize(15)
              .fontWeight(this.tab === 2 ? FontWeight.Medium : FontWeight.Regular)
              .fontColor(this.tab === 2 ? Theme.PRIMARY : Theme.TEXT_SUB)
            Column()
              .width(28)
              .height(2)
              .borderRadius(1)
              .backgroundColor(this.tab === 2 ? Theme.PRIMARY : Color.Transparent)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .onClick(() => {
            this.tab = 2;
            this.reload();
          })
        }
        .width('100%')
        .height(44)
        .padding({ left: 16, right: 16 })

        if (this.trades.length === 0) {
          this.emptyBlock()
        } else {
          Scroll() {
            Column({ space: 16 }) {
              ForEach(this.trades, (t: Trade) => {
                this.tradeCard(t)
              }, (t: Trade) => t.id)
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 8, bottom: 24 })
          }
          .layoutWeight(1)
          .width('100%')
          .scrollBar(BarState.Off)
          .align(Alignment.Top)
        }
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor(Theme.BG)
  }
}
