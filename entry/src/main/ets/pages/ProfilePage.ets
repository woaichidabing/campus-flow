import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { AppStore } from '../service/AppStore';
import { profileStats, ProfileStats } from '../service/Query';
import { NavBar } from '../components/NavBar';

interface MenuItem {
  icon: Resource;
  color: string;
  label: string;
  /** 路由名；空串表示尚未开发（点击给占位提示） */
  route: string;
  /** 是否需要登录才能进入（私有数据页） */
  needLogin: boolean;
}

const MENUS: MenuItem[] = [
  { icon: $r('sys.symbol.doc_text_fill'), color: Theme.PRIMARY, label: '我的订单', route: 'trade', needLogin: true },
  { icon: $r('sys.symbol.local_fill'), color: Theme.PRIMARY, label: '地址管理', route: 'address', needLogin: true },
  { icon: $r('sys.symbol.person_shield'), color: Theme.GREEN, label: '校园认证', route: 'verify', needLogin: false },
  { icon: $r('sys.symbol.list_number'), color: Theme.ORANGE, label: '数据统计', route: 'stats', needLogin: false },
  { icon: $r('sys.symbol.gearshape_fill'), color: Theme.TEXT_SUB, label: '设置', route: 'settings', needLogin: false }
];

/**
 * 个人中心 —— 视觉基准第 8 屏：头像 + 昵称/手机号/认证徽章 + 三列统计 + 菜单卡。
 * 账号信息来自云端登录态；未登录可浏览，写操作与私有页在进入时要求登录。
 * 认证徽章固定显示「未认证」：学生认证模块未接入，不得宣传为真实认证。
 */
@Component
export struct ProfilePage {
  pathStack: NavPathStack = new NavPathStack();
  onBack: () => void = () => {};
  @State publish: number = 0;
  @State favorite: number = 0;
  @State trade: number = 0;
  @StorageProp('dataVersion') @Watch('reload') dataVersion: number = 0;
  @StorageProp('favVersion') @Watch('reload') favVersion: number = 0;
  @StorageProp('tradeVersion') @Watch('reload') tradeVersion: number = 0;
  @StorageProp('authVersion') @Watch('reload') authVersion: number = 0;
  @StorageProp('isLoggedIn') @Watch('reload') isLoggedIn: boolean = false;
  @StorageProp('currentUserName') @Watch('reload') userName: string = '';
  @StorageProp('currentUserId') @Watch('reload') userId: string = '';
  @StorageProp('currentUserPhone') @Watch('reload') userPhone: string = '';

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    const s: ProfileStats = profileStats(
      AppStore.get().listListings(),
      AppStore.get().listFavoriteIds(),
      this.userId,
      AppStore.get().listTrades().length
    );
    this.publish = s.publish;
    this.favorite = s.favorite;
    this.trade = s.trade;
  }

  /** 私有页统一入口：未登录先提示并跳登录页。 */
  private open(route: string, needLogin: boolean): void {
    if (needLogin && !this.isLoggedIn) {
      promptAction.showToast({ message: '请先登录', duration: 1500 });
      this.pathStack.pushPath({ name: 'login' });
      return;
    }
    this.pathStack.pushPath({ name: route });
  }

  // 三列统计用无参 builder 直接读 @State：带值参数的 @Builder 不保证随状态刷新。
  @Builder
  publishCol() {
    Column({ space: 4 }) {
      Text(this.publish.toString())
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.TEXT_MAIN)
      Text('发布')
        .fontSize(12)
        .fontColor(Theme.TEXT_SUB)
    }
    .layoutWeight(1)
    .padding({ top: 10, bottom: 10 })
    .onClick(() => {
      this.open('mypublish', true);
    })
  }

  @Builder
  favoriteCol() {
    Column({ space: 4 }) {
      Text(this.favorite.toString())
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.TEXT_MAIN)
      Text('收藏')
        .fontSize(12)
        .fontColor(Theme.TEXT_SUB)
    }
    .layoutWeight(1)
    .padding({ top: 10, bottom: 10 })
    .onClick(() => {
      this.open('favorites', true);
    })
  }

  @Builder
  tradeCol() {
    Column({ space: 4 }) {
      Text(this.trade.toString())
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.TEXT_MAIN)
      Text('交易')
        .fontSize(12)
        .fontColor(Theme.TEXT_SUB)
    }
    .layoutWeight(1)
    .padding({ top: 10, bottom: 10 })
    .onClick(() => {
      this.open('trade', true);
    })
  }

  @Builder
  menuRow(item: MenuItem) {
    Row({ space: 12 }) {
      SymbolGlyph(item.icon)
        .fontSize(20)
        .fontColor([item.color])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
        .width(24)
      Text(item.label)
        .fontSize(15)
        .fontColor(Theme.TEXT_MAIN)
        .layoutWeight(1)
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(14)
        .fontColor([Theme.TEXT_WEAK])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
    }
    .width('100%')
    .height(52)
    .padding({ left: 16, right: 16 })
    .onClick(() => {
      this.open(item.route, item.needLogin);
    })
  }

  build() {
    Column() {
      NavBar({ title: '个人中心', onBack: () => { this.onBack(); } })

      Scroll() {
        Column({ space: 16 }) {
          // 头区：圆形头像 + 昵称/手机号/认证徽章
          Row({ space: 16 }) {
            Image($r('app.media.avatar_me'))
              .width(80)
              .height(80)
              .borderRadius(40)
              .objectFit(ImageFit.Cover)

            Column({ space: 6 }) {
              Text(this.isLoggedIn ? this.userName : '未登录')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_MAIN)
              Text(this.isLoggedIn ? '手机号：' + this.userPhone : '登录后发布闲置、收藏与发起交易')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
              Row({ space: 4 }) {
                SymbolGlyph($r('sys.symbol.exclamationmark_circle_fill'))
                  .fontSize(12)
                  .fontColor([Theme.ORANGE])
                  .renderingStrategy(SymbolRenderingStrategy.SINGLE)
                Text('未认证 · 演示账号')
                  .fontSize(11)
                  .fontColor(Theme.ORANGE)
              }
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .backgroundColor(Theme.ORANGE_LIGHT)
              .borderRadius(Theme.R_CHIP)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            if (!this.isLoggedIn) {
              Text('去登录')
                .fontSize(13)
                .fontColor(Color.White)
                .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                .backgroundColor(Theme.PRIMARY)
                .borderRadius(Theme.R_PILL)
                .onClick(() => {
                  this.pathStack.pushPath({ name: 'login' });
                })
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8 })

          // 三列统计：发布 / 收藏（进收藏页）/ 交易
          Row() {
            this.publishCol()
            Column()
              .width(1)
              .height(28)
              .backgroundColor(Theme.DIVIDER)
            this.favoriteCol()
            Column()
              .width(1)
              .height(28)
              .backgroundColor(Theme.DIVIDER)
            this.tradeCol()
          }
          .width('100%')
          .padding({ left: 16, right: 16 })

          // 菜单卡：四行 + 行间细线（外层负责左右 16 边距）
          Column() {
            Column() {
              ForEach(MENUS, (item: MenuItem, index: number) => {
                this.menuRow(item)
                if (index < MENUS.length - 1) {
                  // 缩进用 padding：width('100%') + margin 会溢出父容器右边缘
                  Row() {
                    Column()
                      .width('100%')
                      .height(1)
                      .backgroundColor(Theme.DIVIDER)
                  }
                  .width('100%')
                  .padding({ left: 52, right: 16 })
                }
              }, (item: MenuItem) => item.label)
            }
            .width('100%')
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })
          }
          .width('100%')
          .padding({ left: 16, right: 16 })
        }
        .width('100%')
        .padding({ bottom: 96 })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
  }
}
