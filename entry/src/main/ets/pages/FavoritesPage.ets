import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { Listing } from '../model/Listing';
import { Demand } from '../model/Demand';
import { AppStore } from '../service/AppStore';
import { CloudStore } from '../service/CloudStore';
import { pickFavorites, PAGE_SIZE } from '../service/Query';
import { NavBar } from '../components/NavBar';
import { ProductRow } from '../components/ProductRow';
import { PillButton } from '../components/PillButton';

/** 我的收藏 —— 视觉基准第 6 屏：商品/求购双 tab + 行式列表 + 底部「更多 >」。 */
@Component
export struct FavoritesPage {
  pathStack: NavPathStack = new NavPathStack();
  @State tab: number = 0;
  @State favItems: Listing[] = [];
  @State demands: Demand[] = [];
  @State shown: number = PAGE_SIZE;
  @StorageProp('favVersion') @Watch('reload') favVersion: number = 0;
  @StorageProp('isLoggedIn') isLoggedIn: boolean = false;
  @StorageProp('offline') offline: boolean = false;

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    this.favItems = pickFavorites(AppStore.get().listListings(), AppStore.get().listFavoriteIds());
    const ds = AppStore.get().listDemands();
    this.demands = ds.slice().reverse();
  }

  private async toggleFav(id: string): Promise<void> {
    if (this.offline) {
      promptAction.showToast({ message: '离线模式下不能操作，请联网后重试', duration: 1800 });
      return;
    }
    if (!this.isLoggedIn) {
      promptAction.showToast({ message: '请先登录', duration: 1500 });
      this.pathStack.pushPath({ name: 'login' });
      return;
    }
    const err = await CloudStore.toggleFavorite(id);
    if (err.length > 0) {
      promptAction.showToast({ message: err, duration: 1800 });
      return;
    }
    promptAction.showToast({ message: '已取消收藏', duration: 1200 });
    this.reload();
  }

  private openDetail(id: string): void {
    AppStorage.setOrCreate('detailId', id);
    this.pathStack.pushPath({ name: 'detail' });
  }

  private openMatch(demandId: string): void {
    AppStorage.setOrCreate('matchDemandId', demandId);
    this.pathStack.pushPath({ name: 'match' });
  }

  private budgetLabel(d: Demand): string {
    const min = d.budgetMin === undefined ? 0 : d.budgetMin;
    if (d.budget === null && min <= 0) {
      return '未设预算';
    }
    if (min > 0 && d.budget !== null) {
      return '预算 ¥' + min + ' - ¥' + d.budget;
    }
    if (d.budget !== null) {
      return '预算 ≤ ¥' + d.budget;
    }
    return '预算 ≥ ¥' + min;
  }

  @Builder
  moreRow(onTap: () => void) {
    Row({ space: 4 }) {
      Text('更多')
        .fontSize(13)
        .fontColor(Theme.MORE_TEXT)
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(12)
        .fontColor([Theme.MORE_TEXT])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
    }
    .width('100%')
    .height(40)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      onTap();
    })
  }

  @Builder
  emptyBlock(title: string, sub: string, cta: string, onTap: () => void) {
    Column({ space: 12 }) {
      SymbolGlyph($r('sys.symbol.heart'))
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
  demandRow(d: Demand) {
    Row({ space: 12 }) {
      Column() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(22)
          .fontColor([Theme.GREEN])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
      .width(64)
      .height(64)
      .borderRadius(Theme.R_CARD)
      .backgroundColor(Theme.GREEN_LIGHT)
      .justifyContent(FlexAlign.Center)

      Column({ space: 6 }) {
        Text(d.text)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT_MAIN)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.budgetLabel(d))
          .fontSize(13)
          .fontColor(Theme.TEXT_SUB)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text('看匹配')
        .fontSize(12)
        .fontColor(Theme.PRIMARY)
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(14)
        .backgroundColor(Theme.PRIMARY_LIGHT)
        .onClick(() => {
          this.openMatch(d.id);
        })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(Theme.CARD)
    .borderRadius(Theme.R_CARD)
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '我的收藏', onBack: () => { this.pathStack.pop(); } })
        // tab 选中态内联读取 this.tab：带值参数的 @Builder 不随 @State 刷新，故不抽 builder。
        Row() {
          Column({ space: 6 }) {
            Text('商品')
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
            this.shown = PAGE_SIZE;
          })

          Column({ space: 6 }) {
            Text('求购')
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
            this.shown = PAGE_SIZE;
          })
        }
        .width('100%')
        .height(44)
        .padding({ left: 16, right: 16 })

        if (this.tab === 0) {
          if (this.favItems.length === 0) {
            this.emptyBlock('还没有收藏商品', '逛逛闲置市场，点心形收藏', '去逛闲置', () => {
              this.pathStack.pop();
            })
          } else {
            Scroll() {
              Column({ space: 10 }) {
                ForEach(this.favItems.slice(0, this.shown), (item: Listing) => {
                  ProductRow({
                    item: item,
                    fav: true,
                    onTap: () => { this.openDetail(item.id); },
                    onFav: () => { this.toggleFav(item.id); }
                  })
                }, (item: Listing) => item.id)

                if (this.favItems.length > this.shown) {
                  this.moreRow(() => {
                    this.shown += PAGE_SIZE;
                  })
                }
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 8, bottom: 24 })
            }
            .layoutWeight(1)
            .scrollBar(BarState.Off)
            .align(Alignment.Top)
          }
        } else {
          if (this.demands.length === 0) {
            this.emptyBlock('还没有求购需求', '发布一条求购，系统帮你匹配', '去发布求购', () => {
              this.pathStack.pushPath({ name: 'want' });
            })
          } else {
            Scroll() {
              Column({ space: 10 }) {
                ForEach(this.demands.slice(0, this.shown), (d: Demand) => {
                  this.demandRow(d)
                }, (d: Demand) => d.id)
                if (this.demands.length > this.shown) {
                  this.moreRow(() => {
                    this.shown += PAGE_SIZE;
                  })
                }
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 8, bottom: 24 })
            }
            .layoutWeight(1)
            .scrollBar(BarState.Off)
            .align(Alignment.Top)
          }
        }
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor(Theme.BG)
  }
}
