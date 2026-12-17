import { Theme } from '../common/Theme';
import { Listing } from '../model/Listing';
import { Demand, MatchResult } from '../model/Demand';
import { AppStore } from '../service/AppStore';
import { match, DEFAULT_WEIGHTS } from '../service/Match';
import { NavBar } from '../components/NavBar';
import { Chip } from '../components/Chip';
import { PillButton } from '../components/PillButton';

/** 智能匹配 —— 视觉基准第 5 屏：匹配度圆环 + 理由勾选 + 结果卡 + 换一批。 */
@Component
export struct MatchPage {
  pathStack: NavPathStack = new NavPathStack();
  @State demand: Demand | null = null;
  @State results: MatchResult[] = [];
  @State idx: number = 0;
  private listings: Listing[] = [];

  aboutToAppear(): void {
    this.listings = AppStore.get().listListings();
    const id = AppStorage.get<string>('matchDemandId');
    let d: Demand | null = null;
    if (id !== undefined) {
      for (const x of AppStore.get().listDemands()) {
        if (x.id === id) {
          d = x;
        }
      }
    }
    if (d === null) {
      d = AppStore.get().lastDemand();
    }
    this.demand = d;
    if (d !== null) {
      // 需求缺 ownerId 时用当前登录 uid 兜底：自己发布的商品不推荐给自己
      const uid = AppStorage.get<string>('currentUserId');
      this.results = match(d, this.listings, DEFAULT_WEIGHTS, uid === undefined ? '' : uid);
    }
  }

  private current(): MatchResult | null {
    if (this.idx < this.results.length) {
      return this.results[this.idx];
    }
    return null;
  }

  private currentScore(): number {
    const cur = this.current();
    return cur === null ? 0 : cur.score;
  }

  private currentReasons(): string[] {
    const cur = this.current();
    return cur === null ? [] : cur.reasons;
  }

  /** 卡片数据入口：@Builder 内不允许局部声明，统一经此方法读状态。 */
  private cardItem(): Listing {
    const cur = this.currentItem();
    return cur === null ? this.listings[0] : cur;
  }

  private currentItem(): Listing | null {
    const cur = this.current();
    if (cur === null) {
      return null;
    }
    for (const x of this.listings) {
      if (x.id === cur.itemId) {
        return x;
      }
    }
    return null;
  }

  private openDetail(id: string): void {
    AppStorage.setOrCreate('detailId', id);
    this.pathStack.pushPath({ name: 'detail' });
  }

  @Builder
  emptyBlock(title: string, sub: string, cta: string, onTap: () => void) {
    Column({ space: 12 }) {
      SymbolGlyph($r('sys.symbol.magnifyingglass'))
        .fontSize(40)
        .fontColor([Theme.TEXT_WEAK])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      Text(title)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT_MAIN)
      Text(sub)
        .fontSize(12)
        .fontColor(Theme.TEXT_SUB)
      Column() {
        PillButton({ label: cta, kind: 'light', onTap: onTap })
      }
      .width(200)
      .margin({ top: 8 })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  reasonRow(reason: string) {
    Row({ space: 8 }) {
      Stack() {
        Column()
          .width(18)
          .height(18)
          .borderRadius(9)
          .backgroundColor(Theme.GREEN)
        Text('✓')
          .fontSize(10)
          .fontColor(Color.White)
      }
      .width(18)
      .height(18)

      Text(reason)
        .fontSize(13)
        .fontColor(Theme.TEXT_MAIN)
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  resultCard() {
    // 无参读取状态：@Builder 对象传值不随 @State 刷新（换一批曾出现理由与卡片错位）
    Row({ space: 12 }) {
      if (this.cardItem().images.length > 0) {
        Image(this.cardItem().images[0])
          .width(72)
          .height(72)
          .borderRadius(Theme.R_CARD)
          .objectFit(ImageFit.Cover)
      } else {
        Column() {
          SymbolGlyph($r('sys.symbol.bag_fill'))
            .fontSize(24)
            .fontColor([Theme.TEXT_WEAK])
            .renderingStrategy(SymbolRenderingStrategy.SINGLE)
        }
        .width(72)
        .height(72)
        .borderRadius(Theme.R_CARD)
        .backgroundColor(Theme.FILL)
        .justifyContent(FlexAlign.Center)
      }

      Column({ space: 6 }) {
        Text(this.cardItem().title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT_MAIN)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Row({ space: 8 }) {
          Text('¥' + this.cardItem().price)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.PRICE_RED)
          Chip({ label: this.cardItem().condition })
        }
        Text('查看详情')
          .fontSize(12)
          .fontColor(Color.White)
          .textAlign(TextAlign.Center)
          .height(32)
          .padding({ left: 18, right: 18 })
          .borderRadius(16)
          .backgroundColor(Theme.GREEN)
          .alignSelf(ItemAlign.End)
          .onClick(() => {
            this.openDetail(this.cardItem().id);
          })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Theme.PRIMARY_LIGHT)
    .borderRadius(Theme.R_CARD)
    .alignItems(VerticalAlign.Center)
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '智能匹配', onBack: () => { this.pathStack.pop(); } })
        if (this.demand === null) {
          this.emptyBlock('还没有求购需求', '发布一条求购，立即为你匹配', '去发布求购', () => {
            this.pathStack.pushPath({ name: 'want' });
          })
        } else if (this.results.length === 0) {
          this.emptyBlock('暂无匹配结果', '试试放宽预算或成色要求', '返回修改', () => {
            this.pathStack.pop();
          })
        } else {
          Scroll() {
            Column({ space: 16 }) {
              Stack() {
                Progress({ value: this.currentScore(), total: 100, type: ProgressType.Ring })
                  .width(150)
                  .height(150)
                  .color(Theme.GREEN)
                  .style({ strokeWidth: 12 })
                Column({ space: 2 }) {
                  Text(this.currentScore() + '%')
                    .fontSize(32)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.TEXT_MAIN)
                  Text('匹配度')
                    .fontSize(12)
                    .fontColor(Theme.TEXT_SUB)
                }
              }
              .width(150)
              .height(150)
              .margin({ top: 12 })

              Text('为您找到 ' + this.results.length + ' 个匹配结果')
                .fontSize(14)
                .fontColor(Theme.TEXT_SUB)

              Column({ space: 10 }) {
                ForEach(this.currentReasons(), (r: string) => {
                  this.reasonRow(r)
                }, (r: string) => r)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)

              if (this.currentItem() !== null) {
                this.resultCard()
              }

              PillButton({ label: '换一批', kind: 'light', onTap: () => {
                this.idx = (this.idx + 1) % this.results.length;
              } })
            }
            .width('100%')
            .padding({ left: 16, right: 16, bottom: 24 })
          }
          .layoutWeight(1)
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