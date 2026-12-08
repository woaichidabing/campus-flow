import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { AppStore } from '../service/AppStore';
import { profileStats, ProfileStats } from '../service/Query';
import { CURRENT_USER_ID, CURRENT_USER_NAME, CURRENT_USER_STUDENT_ID } from '../data/SeedData';
import { NavBar } from '../components/NavBar';

interface MenuItem {
  icon: Resource;
  color: string;
  label: string;
  /** 路由名；空串表示尚未开发（点击给占位提示） */
  route: string;
}

const MENUS: MenuItem[] = [
  { icon: $r('sys.symbol.doc_text_fill'), color: Theme.PRIMARY, label: '我的订单', route: 'trade' },
  { icon: $r('sys.symbol.local_fill'), color: Theme.PRIMARY, label: '地址管理', route: 'address' },
  { icon: $r('sys.symbol.person_shield'), color: Theme.GREEN, label: '校园认证', route: 'verify' },
  { icon: $r('sys.symbol.list_number'), color: Theme.ORANGE, label: '数据统计', route: 'stats' },
  { icon: $r('sys.symbol.gearshape_fill'), color: Theme.TEXT_SUB, label: '设置', route: 'settings' }
];

/** 个人中心 —— 视觉基准第 8 屏：头像 + 昵称/学号/已认证 + 三列统计 + 四行菜单卡。 */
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

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    const s: ProfileStats = profileStats(
      AppStore.get().listListings(),
      AppStore.get().listFavoriteIds(),
      CURRENT_USER_ID,
      AppStore.get().listTrades().length
    );
    this.publish = s.publish;
    this.favorite = s.favorite;
    this.trade = s.trade;
  }

  private todo(name: string): void {
    promptAction.showToast({ message: `「${name}」页面后续开发`, duration: 1500 });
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
      this.pathStack.pushPath({ name: 'mypublish' });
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
      this.pathStack.pushPath({ name: 'favorites' });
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
      this.pathStack.pushPath({ name: 'trade' });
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
      if (item.route.length > 0) {
        this.pathStack.pushPath({ name: item.route });
      } else {
        this.todo(item.label);
      }
    })
  }

  build() {
    Column() {
      NavBar({ title: '个人中心', onBack: () => { this.onBack(); } })

      Scroll() {
        Column({ space: 16 }) {
          // 头区：圆形头像 + 昵称/学号/已认证徽章
          Row({ space: 16 }) {
            Image($r('app.media.avatar_me'))
              .width(80)
              .height(80)
              .borderRadius(40)
              .objectFit(ImageFit.Cover)

            Column({ space: 6 }) {
              Text(CURRENT_USER_NAME)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_MAIN)
              Text('学号：' + CURRENT_USER_STUDENT_ID)
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
              Row({ space: 4 }) {
                SymbolGlyph($r('sys.symbol.checkmark_circle_fill'))
                  .fontSize(12)
                  .fontColor([Theme.ORANGE])
                  .renderingStrategy(SymbolRenderingStrategy.SINGLE)
                Text('已认证')
                  .fontSize(11)
                  .fontColor(Theme.PRIMARY)
              }
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .backgroundColor(Theme.PRIMARY_LIGHT)
              .borderRadius(Theme.R_CHIP)
            }
            .alignItems(HorizontalAlign.Start)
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
