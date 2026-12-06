import { Theme } from '../common/Theme';

/**
 * 底部导航（5 项）：首页 / 分类 / 发布（中间蓝色圆形凸起）/ 消息 / 我的。
 * 参考图：白底、顶部 20fp 圆角，选中项科技蓝，未选中灰。
 */
@Component
export struct HomeTabBar {
  @Prop current: number = 0;
  /** 消息未读数；0 不显示角标 */
  @Prop unread: number = 0;
  onSelect: (index: number) => void = () => {};

  private goPublish(): void {
    this.onSelect(2);
  }

  @Builder
  tabItem(index: number, icon: Resource, label: string) {
    Column({ space: 3 }) {
      SymbolGlyph(icon)
        .fontSize(22)
        .fontColor([this.current === index ? Theme.PRIMARY : Theme.TEXT_WEAK])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      Text(label)
        .fontSize(11)
        .fontColor(this.current === index ? Theme.PRIMARY : Theme.TEXT_WEAK)
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.onSelect(index);
    })
  }

  build() {
    Row() {
      this.tabItem(0, $r('sys.symbol.house_fill'), '首页')
      this.tabItem(1, $r('sys.symbol.square_grid_2x2'), '分类')

      // 中间「发布」：蓝色圆形凸起 + 白色加号
      Column({ space: 3 }) {
        Stack() {
          Column()
            .width(46)
            .height(46)
            .borderRadius(23)
            .backgroundColor(Theme.PRIMARY)
            .shadow({ radius: 12, color: 'rgba(52,120,246,0.35)', offsetY: 4 })
          SymbolGlyph($r('sys.symbol.plus'))
            .fontSize(24)
            .fontColor([Color.White])
            .renderingStrategy(SymbolRenderingStrategy.SINGLE)
        }
        .width(46)
        .height(22)
        .offset({ y: -12 })
        .onClick(() => {
          this.goPublish();
        })

        Text('发布')
          .fontSize(11)
          .fontColor(Theme.TEXT_SUB)
          .onClick(() => {
            this.goPublish();
          })
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)

      // 「消息」内联读 this.unread：带值参数的 @Builder 不随 @State 刷新，角标需实时更新
      Column({ space: 3 }) {
        Stack() {
          SymbolGlyph($r('sys.symbol.message'))
            .fontSize(22)
            .fontColor([this.current === 3 ? Theme.PRIMARY : Theme.TEXT_WEAK])
            .renderingStrategy(SymbolRenderingStrategy.SINGLE)
          if (this.unread > 0) {
            Text(this.unread > 99 ? '99+' : this.unread.toString())
              .fontSize(10)
              .fontColor(Color.White)
              .textAlign(TextAlign.Center)
              .constraintSize({ minWidth: 16 })
              .height(16)
              .padding({ left: 4, right: 4 })
              .borderRadius(8)
              .backgroundColor(Theme.FAV_RED)
              .position({ x: 14, y: -4 })
          }
        }
        .width(28)
        .height(26)

        Text('消息')
          .fontSize(11)
          .fontColor(this.current === 3 ? Theme.PRIMARY : Theme.TEXT_WEAK)
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.onSelect(3);
      })

      this.tabItem(4, $r('sys.symbol.person'), '我的')
    }
    .width('100%')
    .height(72)
    .padding({ top: 10, bottom: 12 })
    .backgroundColor(Theme.CARD)
    .borderRadius({ topLeft: 20, topRight: 20 })
    .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: -2 })
  }
}