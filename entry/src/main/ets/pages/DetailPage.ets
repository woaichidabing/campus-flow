import { promptAction } from '@kit.ArkUI';
import { pasteboard } from '@kit.BasicServicesKit';
import { Theme } from '../common/Theme';
import { Listing } from '../model/Listing';
import { AppStore } from '../service/AppStore';
import { CloudStore } from '../service/CloudStore';
import { hasOngoingTrade, hasFinishedTrade } from '../service/TradeFlow';
import { shareText } from '../service/ShareFlow';
import { sellerNameOf } from '../data/SeedData';
import { Chip } from '../components/Chip';
import { PillButton } from '../components/PillButton';

/** 商品详情 —— 视觉基准第 2 屏：沉浸大图 + 价格/标签 + 卖家 + 描述 + 地点 + 底部操作。 */
@Component
export struct DetailPage {
  pathStack: NavPathStack = new NavPathStack();
  @StorageProp('detailId') detailId: string = '';
  @State item: Listing | null = null;
  @StorageLink('detailFav') fav: boolean = false;
  /** 该商品是否已有已完成交易（不可再发起） */
  @State sold: boolean = false;
  /** 交易状态变化后回到本页需重算「已售出」，否则按钮仍可点 */
  @StorageProp('tradeVersion') @Watch('reload') tradeVersion: number = 0;
  @StorageProp('favVersion') @Watch('reload') favVersion: number = 0;
  @StorageProp('isLoggedIn') @Watch('reload') isLoggedIn: boolean = false;
  @StorageProp('currentUserId') currentUserId: string = '';
  @StorageProp('offline') offline: boolean = false;
  @State busy: boolean = false;

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    this.item = AppStore.get().getListing(this.detailId);
    if (this.item !== null) {
      this.sold = this.item.sold === true || hasFinishedTrade(AppStore.get().listTrades(), this.item.id);
      AppStorage.setOrCreate('detailFav', AppStore.get().isFavorite(this.item.id));
    }
  }

  /** 写操作前置：离线禁写、未登录跳登录。返回 false 表示已拦截。 */
  private guard(): boolean {
    if (this.offline) {
      promptAction.showToast({ message: '离线模式下不能操作，请联网后重试', duration: 1800 });
      return false;
    }
    if (!this.isLoggedIn) {
      promptAction.showToast({ message: '请先登录', duration: 1500 });
      this.pathStack.pushPath({ name: 'login' });
      return false;
    }
    return true;
  }

  /** 分享：把「标题 + 价格 + 面交地点」复制到剪贴板，方便粘贴到聊天窗口。 */
  private share(): void {
    const item = this.item;
    if (item === null) {
      return;
    }
    const text = shareText(item.title, item.price, item.meetupLocation);
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      promptAction.showToast({ message: '已复制商品信息，去粘贴分享吧', duration: 1500 });
    }).catch(() => {
      promptAction.showToast({ message: '复制失败，请重试', duration: 1500 });
    });
  }

  private async toggleFav(): Promise<void> {
    if (this.item === null || this.busy || !this.guard()) {
      return;
    }
    const next = !AppStore.get().isFavorite(this.item.id);
    this.busy = true;
    const err = await CloudStore.toggleFavorite(this.item.id);
    this.busy = false;
    if (err.length > 0) {
      promptAction.showToast({ message: err, duration: 1800 });
      return;
    }
    AppStorage.setOrCreate('detailFav', next);
    promptAction.showToast({ message: next ? '已收藏' : '已取消收藏', duration: 1200 });
  }

  private sellerName(): string {
    const item = this.item;
    if (item === null) {
      return '';
    }
    return item.sellerName !== undefined && item.sellerName.length > 0 ? item.sellerName : sellerNameOf(item.sellerId);
  }

  /** 立即联系：云端生成一条进行中的交易并进入交易管理；本人商品、已完成与重复发起都由云端拦下。 */
  private async contactSeller(): Promise<void> {
    const item = this.item;
    if (item === null || this.busy) {
      return;
    }
    if (item.sellerId === this.currentUserId && this.currentUserId.length > 0) {
      promptAction.showToast({ message: '这是你发布的商品', duration: 1500 });
      return;
    }
    if (hasFinishedTrade(AppStore.get().listTrades(), item.id)) {
      this.sold = true;
      promptAction.showToast({ message: '该商品已交易完成', duration: 1500 });
      return;
    }
    if (hasOngoingTrade(AppStore.get().listTrades(), item.id)) {
      promptAction.showToast({ message: '交易已在进行中', duration: 1500 });
      this.pathStack.pushPath({ name: 'trade' });
      return;
    }
    if (!this.guard()) {
      return;
    }
    this.busy = true;
    const err = await CloudStore.createTrade(item.id);
    this.busy = false;
    if (err.length > 0) {
      promptAction.showToast({ message: err, duration: 1800 });
      return;
    }
    promptAction.showToast({ message: '已发起交易', duration: 1500 });
    this.pathStack.pushPath({ name: 'trade' });
  }

  private timeLabel(): string {
    const c = this.item !== null ? this.item.createdAt : '';
    if (c.length === 0 || c === '刚刚') {
      return '刚刚发布';
    }
    const t = Date.parse(c.replace(' ', 'T'));
    if (isNaN(t)) {
      return c + '发布';
    }
    const min = Math.floor((Date.now() - t) / 60000);
    if (min < 1) {
      return '刚刚发布';
    }
    if (min < 60) {
      return min + '分钟前发布';
    }
    const h = Math.floor(min / 60);
    if (h < 24) {
      return h + '小时前发布';
    }
    return Math.floor(h / 24) + '天前发布';
  }

  @Builder
  overlayBtn(icon: Resource, onTap: () => void) {
    Stack() {
      Column()
        .width(34)
        .height(34)
        .borderRadius(17)
        .backgroundColor('rgba(20,28,45,0.45)')
      SymbolGlyph(icon)
        .fontSize(16)
        .fontColor([Color.White])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
    }
    .width(34)
    .height(34)
    .onClick(onTap)
  }

  build() {
    NavDestination() {
      Column() {
        Scroll() {
          Column({ space: 12 }) {
            // 沉浸大图 + 浮层按钮
            Stack({ alignContent: Alignment.TopStart }) {
              if (this.item !== null && this.item.images.length > 0) {
                Image(this.item.images[0])
                  .width('100%')
                  .height(300)
                  .objectFit(ImageFit.Cover)
              } else {
                Column()
                  .width('100%')
                  .height(300)
                  .backgroundColor(Theme.FILL)
              }
              Row() {
                this.overlayBtn($r('sys.symbol.chevron_left'), () => {
                  this.pathStack.pop();
                })
                Blank()
                Stack() {
                  Column()
                    .width(34)
                    .height(34)
                    .borderRadius(17)
                    .backgroundColor('rgba(20,28,45,0.45)')
                  SymbolGlyph(this.fav ? $r('sys.symbol.heart_fill') : $r('sys.symbol.heart'))
                    .fontSize(16)
                    .fontColor([this.fav ? Theme.FAV_RED : Color.White])
                    .renderingStrategy(SymbolRenderingStrategy.SINGLE)
                }
                .width(34)
                .height(34)
                .onClick(() => {
                  this.toggleFav();
                })
                this.overlayBtn($r('sys.symbol.share'), () => {
                  this.share();
                })
              }
              .width('100%')
              .padding(12)
            }
            .width('100%')
            .height(300)
            .borderRadius(Theme.R_BANNER)
            .clip(true)

            if (this.item !== null) {
              Column({ space: 10 }) {
                Text('¥' + this.item.price)
                  .fontSize(34)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.PRICE_RED)
                Text(this.item.title)
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Theme.TEXT_MAIN)
                Row({ space: 8 }) {
                  Chip({ label: this.item.condition })
                  Chip({ label: this.item.category })
                }
                Divider().color(Theme.DIVIDER)
                Row({ space: 10 }) {
                  Stack() {
                    Column().width(38).height(38).borderRadius(19).backgroundColor(Theme.PRIMARY_LIGHT)
                    SymbolGlyph($r('sys.symbol.person_fill'))
                      .fontSize(18)
                      .fontColor([Theme.PRIMARY])
                      .renderingStrategy(SymbolRenderingStrategy.SINGLE)
                  }.width(38).height(38)
                  Column({ space: 2 }) {
                    Text(this.sellerName())
                      .fontSize(14)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Theme.TEXT_MAIN)
                    Text(this.timeLabel())
                      .fontSize(11)
                      .fontColor(Theme.TEXT_WEAK)
                  }.alignItems(HorizontalAlign.Start)
                  Blank()
                  Text('+ 关注')
                    .fontSize(12)
                    .fontColor(Theme.PRIMARY)
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .borderRadius(14)
                    .backgroundColor(Theme.PRIMARY_LIGHT)
                }
                .width('100%')

                Text('商品描述')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT_MAIN)
                Text(this.item.description)
                  .fontSize(14)
                  .fontColor(Theme.TEXT_SUB)
                  .lineHeight(22)
                Row({ space: 6 }) {
                  SymbolGlyph($r('sys.symbol.local_fill'))
                    .fontSize(14)
                    .fontColor([Theme.TEXT_WEAK])
                    .renderingStrategy(SymbolRenderingStrategy.SINGLE)
                  Text(this.item.meetupLocation)
                    .fontSize(12)
                    .fontColor(Theme.TEXT_SUB)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
              .padding(16)
              .backgroundColor(Theme.CARD)
              .borderRadius(Theme.R_BANNER)
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 16 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)

        Row({ space: 10 }) {
          Column() {
            PillButton({ label: this.fav ? '已收藏' : '收藏', kind: 'outline', onTap: () => { this.toggleFav(); } })
          }.width(110)
          Column() {
            PillButton({ label: this.sold ? '已售出' : '立即联系', kind: this.sold ? 'disabled' : 'primary', onTap: () => {
              this.contactSeller();
            } })
          }.layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 10, bottom: 14 })
        .backgroundColor(Theme.CARD)
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor(Theme.BG)
  }
}