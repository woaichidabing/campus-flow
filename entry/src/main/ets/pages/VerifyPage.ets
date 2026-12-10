import { Theme } from '../common/Theme';
import { AppStore } from '../service/AppStore';
import { DEFAULT_CAMPUS } from '../data/Campus';
import { NavBar } from '../components/NavBar';

/**
 * 校园认证 —— 只读状态页。
 * 学生认证模块尚未接入：本页固定显示「未认证」，并明确说明演示账号不是真实学生身份认证
 * （02/08 文档红线：不得把模拟认证宣传为真实认证）。
 */
@Component
export struct VerifyPage {
  pathStack: NavPathStack = new NavPathStack();
  @State campus: string = DEFAULT_CAMPUS;
  @StorageProp('authVersion') authVersion: number = 0;
  @StorageProp('isLoggedIn') isLoggedIn: boolean = false;
  @StorageProp('currentUserName') userName: string = '';
  @StorageProp('currentUserPhone') userPhone: string = '';

  aboutToAppear(): void {
    const saved = AppStore.get().getCampus();
    this.campus = saved.length > 0 ? saved : DEFAULT_CAMPUS;
  }

  // 只读入参、不读 @State，可安全用带参 builder（校区在本页生命周期内不变）
  @Builder
  infoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor(Theme.TEXT_SUB)
        .width(88)
      Text(value)
        .fontSize(14)
        .fontColor(Theme.TEXT_MAIN)
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
  }

  @Builder
  line() {
    Row() {
      Column()
        .width('100%')
        .height(1)
        .backgroundColor(Theme.DIVIDER)
    }
    .width('100%')
    .padding({ left: 16, right: 16 })
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '校园认证', onBack: () => { this.pathStack.pop(); } })

        Scroll() {
          Column({ space: 16 }) {
            // 认证结果卡：固定未认证
            Column({ space: 8 }) {
              Row({ space: 8 }) {
                SymbolGlyph($r('sys.symbol.exclamationmark_circle_fill'))
                  .fontSize(24)
                  .fontColor([Theme.ORANGE])
                  .renderingStrategy(SymbolRenderingStrategy.SINGLE)
                Text('未认证')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT_MAIN)
              }

              Text('学生认证模块尚未接入，当前账号为演示账号，非真实学生身份认证。')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
            }
            .width('100%')
            .padding(16)
            .alignItems(HorizontalAlign.Start)
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            // 账号信息卡
            Column() {
              this.infoRow('姓名', this.isLoggedIn ? this.userName : '未登录')
              this.line()
              this.infoRow('手机号', this.isLoggedIn ? this.userPhone : '—')
              this.line()
              this.infoRow('所在校区', this.campus)
              this.line()
              this.infoRow('认证方式', '未接入')
            }
            .width('100%')
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            Text('演示账号 · 非真实学生认证')
              .fontSize(12)
              .fontColor(Theme.ORANGE)
              .width('100%')
              .textAlign(TextAlign.Center)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 96 })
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
    .hideTitleBar(true)
    .backgroundColor(Theme.BG)
  }
}
