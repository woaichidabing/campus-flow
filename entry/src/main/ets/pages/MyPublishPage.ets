import { Theme } from '../common/Theme';
import { Listing } from '../model/Listing';
import { AppStore } from '../service/AppStore';
import { ownListings } from '../service/Query';
import { NavBar } from '../components/NavBar';
import { ProductRow } from '../components/ProductRow';
import { PillButton } from '../components/PillButton';

/**
 * 我的发布 —— 个人中心「发布」统计列的落地页。
 * 参考图未提供该屏，沿用第 6 屏收藏页的行式列表与空态风格（ProductRow + PillButton），不自创视觉。
 */
@Component
export struct MyPublishPage {
  pathStack: NavPathStack = new NavPathStack();
  @State items: Listing[] = [];
  @StorageProp('dataVersion') @Watch('reload') dataVersion: number = 0;
  @StorageProp('authVersion') @Watch('reload') authVersion: number = 0;
  @StorageProp('currentUserId') @Watch('reload') currentUserId: string = '';

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    this.items = ownListings(AppStore.get().listListings(), this.currentUserId);
  }

  private openDetail(id: string): void {
    AppStorage.setOrCreate('detailId', id);
    this.pathStack.pushPath({ name: 'detail' });
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '我的发布', onBack: () => { this.pathStack.pop(); } })

        if (this.items.length === 0) {
          Column({ space: 12 }) {
            SymbolGlyph($r('sys.symbol.bag_fill'))
              .fontSize(40)
              .fontColor([Theme.TEXT_WEAK])
              .renderingStrategy(SymbolRenderingStrategy.SINGLE)
            Text('还没有发布过闲置')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT_MAIN)
            Text('把闲置发上来，让需求找到你')
              .fontSize(12)
              .fontColor(Theme.TEXT_SUB)
            Column() {
              PillButton({
                label: '去发布',
                kind: 'light',
                onTap: () => { this.pathStack.pushPath({ name: 'publish' }); }
              })
            }
            .width(200)
            .margin({ top: 8 })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          Scroll() {
            Column({ space: 10 }) {
              ForEach(this.items, (item: Listing) => {
                ProductRow({
                  item: item,
                  fav: false,
                  showFav: false,
                  onTap: () => { this.openDetail(item.id); }
                })
              }, (item: Listing) => item.id + '-' + item.title + '-' + item.price.toString())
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
