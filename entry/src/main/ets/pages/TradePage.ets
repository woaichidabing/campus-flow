import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { Trade, TradeStep, TRADE_ALL, TRADE_ONGOING, TRADE_DONE, STEP_CURRENT } from '../model/Trade';
import { AppStore } from '../service/AppStore';
import { filterTrades } from '../service/Query';
import { bookTrade, completeTrade, formatTradeTime, newestFirst } from '../service/TradeFlow';
import { buildMessage } from '../service/MessageFlow';
import { MSG_BOOKED, MSG_DONE } from '../model/Message';
import { NavBar } from '../components/NavBar';
import { TimelineItem } from '../components/TimelineItem';

const TABS: string[] = [TRADE_ALL, TRADE_ONGOING, TRADE_DONE];

/** 交易管理 —— 视觉基准第 7 屏：三 tab + 竖向时间线 + 底部交易商品卡；进行中交易可预约面交、确认完成。 */
@Component
export struct TradePage {
  pathStack: NavPathStack = new NavPathStack();
  @State tab: number = 0;
  @State trades: Trade[] = [];
  /** 正在展开「预约面交」输入的交易 id，空串表示未展开 */
  @State activeId: string = '';
  @State bookText: string = '';

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    this.trades = newestFirst(filterTrades(AppStore.get().listTrades(), TABS[this.tab]));
  }

  private openDetail(id: string): void {
    AppStorage.setOrCreate('detailId', id);
    this.pathStack.pushPath({ name: 'detail' });
  }

  private hasCurrent(t: Trade): boolean {
    for (let i = 0; i < t.steps.length; i++) {
      if (t.steps[i].state === STEP_CURRENT) {
        return true;
      }
    }
    return false;
  }

  /** 列表 key 带数据指纹与展开态：数据或展开状态一变就重建该项，规避带参 builder 不刷新的坑。 */
  private tradeKey(t: Trade): string {
    const parts: string[] = [];
    for (let i = 0; i < t.steps.length; i++) {
      parts.push(t.steps[i].state + t.steps[i].time + t.steps[i].note);
    }
    return t.id + '|' + t.status + '|' + this.activeId + '|' + parts.join('|');
  }

  private book(t: Trade): void {
    const text = this.bookText.trim();
    if (text.length === 0) {
      promptAction.showToast({ message: '请填写预约时间', duration: 1200 });
      return;
    }
    const next = bookTrade(t, text);
    AppStore.get().updateTrade(next);
    this.pushMessage(MSG_BOOKED, next, text, formatTradeTime(new Date()));
    AppStore.bumpTrade();
    this.activeId = '';
    this.bookText = '';
    this.reload();
    promptAction.showToast({ message: '已预约面交', duration: 1200 });
  }

  private finish(t: Trade): void {
    const now = formatTradeTime(new Date());
    const next = completeTrade(t, now);
    AppStore.get().updateTrade(next);
    // 消息时间复用时间线完成时间，避免两次取时间跨分钟不一致
    this.pushMessage(MSG_DONE, next, '', now);
    AppStore.bumpTrade();
    this.activeId = '';
    this.reload();
    promptAction.showToast({ message: '交易已完成', duration: 1200 });
  }

  /** 交易动态消息：预约与完成各生成一条未读消息；nowText 由调用方传入，与时间线保持同一时刻。 */
  private pushMessage(kind: string, trade: Trade, appointment: string, nowText: string): void {
    const msg = buildMessage(kind, trade, AppStore.nextMessageId(), nowText, appointment);
    if (msg !== null) {
      AppStore.get().addMessage(msg);
      AppStore.bumpMsg();
    }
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

  /** 交易商品封面：优先用商品自己的图（种子资源或用户上传的本地 URI），没有则占位图标。 */
  private coverOf(t: Trade): ResourceStr | null {
    const it = AppStore.get().getListing(t.listingId);
    if (it !== null && it.images.length > 0) {
      return it.images[0];
    }
    return null;
  }

  // 商品卡只读入参、不读 @State，可安全用带参 builder
  @Builder
  goodsCard(t: Trade) {
    Row({ space: 12 }) {
      if (this.coverOf(t) !== null) {
        Image(this.coverOf(t) as ResourceStr)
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
            this.activeId = '';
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
            this.activeId = '';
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
            this.activeId = '';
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
                Column({ space: 12 }) {
                  // 时间线白卡（进行中交易在卡内底部带操作区）
                  Column() {
                    Column() {
                      ForEach(t.steps, (s: TradeStep, index: number) => {
                        TimelineItem({ step: s, last: index === t.steps.length - 1 })
                      }, (s: TradeStep, index: number) => t.id + '-' + index.toString())
                    }
                    .width('100%')
                    .padding({ left: 16, right: 16, top: 16, bottom: 16 })

                    if (this.hasCurrent(t)) {
                      Divider().color(Theme.DIVIDER)
                      if (this.activeId === t.id) {
                        Column({ space: 8 }) {
                          Row({ space: 8 }) {
                            TextInput({ placeholder: '如 12-08 18:00 图书馆门口', text: this.bookText })
                              .placeholderColor(Theme.TEXT_WEAK)
                              .placeholderFont({ size: 13 })
                              .fontSize(13)
                              .fontColor(Theme.TEXT_MAIN)
                              .caretColor(Theme.PRIMARY)
                              .backgroundColor(Theme.FILL)
                              .borderRadius(Theme.R_CHIP)
                              .height(38)
                              .layoutWeight(1)
                              .padding({ left: 12, right: 12 })
                              .onChange((value: string) => {
                                this.bookText = value;
                              })
                            Text('确认预约')
                              .fontSize(13)
                              .fontColor(Color.White)
                              .height(38)
                              .padding({ left: 14, right: 14 })
                              .borderRadius(19)
                              .backgroundColor(Theme.GREEN)
                              .onClick(() => {
                                this.book(t);
                              })
                          }
                          .width('100%')

                          Text('取消')
                            .fontSize(12)
                            .fontColor(Theme.TEXT_SUB)
                            .onClick(() => {
                              this.activeId = '';
                            })
                        }
                        .width('100%')
                        .padding({ left: 16, right: 16, top: 12, bottom: 14 })
                        .alignItems(HorizontalAlign.End)
                      } else {
                        Row({ space: 10 }) {
                          Text('预约面交')
                            .fontSize(14)
                            .fontColor(Theme.PRIMARY)
                            .textAlign(TextAlign.Center)
                            .layoutWeight(1)
                            .height(38)
                            .borderRadius(19)
                            .border({ width: 1, color: Theme.PRIMARY })
                            .onClick(() => {
                              this.activeId = t.id;
                              // 校园信息页点选过的常用面交地点直接预填，可继续修改
                              this.bookText = AppStore.get().getMeetupSpot();
                            })
                          Text('确认交易完成')
                            .fontSize(14)
                            .fontColor(Color.White)
                            .textAlign(TextAlign.Center)
                            .layoutWeight(1)
                            .height(38)
                            .borderRadius(19)
                            .backgroundColor(Theme.GREEN)
                            .onClick(() => {
                              this.finish(t);
                            })
                        }
                        .width('100%')
                        .padding({ left: 16, right: 16, top: 12, bottom: 14 })
                      }
                    }
                  }
                  .width('100%')
                  .backgroundColor(Theme.CARD)
                  .borderRadius(16)

                  // 交易商品卡
                  this.goodsCard(t)
                }
                .width('100%')
              }, (t: Trade) => this.tradeKey(t))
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
