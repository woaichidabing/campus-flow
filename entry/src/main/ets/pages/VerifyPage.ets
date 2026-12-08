import { Theme } from '../common/Theme';
import { AppStore } from '../service/AppStore';
import { CURRENT_USER_NAME, CURRENT_USER_STUDENT_ID } from '../data/SeedData';
import { DEFAULT_CAMPUS } from '../data/Campus';
import { NavBar } from '../components/NavBar';

/**
 * 校园认证 —— 只读状态页：展示认证结果与核验信息。
 * 参考图未提供该屏，沿用现有卡片范式；认证信息来自本地常量与当前校区，不提供修改入口。
 */
@Component
export struct VerifyPage {
  pathStack: NavPathStack = new NavPathStack();
  @State campus: string = DEFAULT_CAMPUS;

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
            // 认证结果卡
            Column({ space: 8 }) {
              Row({ space: 8 }) {
                SymbolGlyph($r('sys.symbol.checkmark_circle_fill'))
                  .fontSize(24)
                  .fontColor([Theme.GREEN])
                  .renderingStrategy(SymbolRenderingStrategy.SINGLE)
                Text('已认证')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT_MAIN)
              }

              Text('已完成本校学生身份核验，可发布闲置、发起交易与预约面交。')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
            }
            .width('100%')
            .padding(16)
            .alignItems(HorizontalAlign.Start)
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            // 核验信息卡
            Column() {
              this.infoRow('姓名', CURRENT_USER_NAME)
              this.line()
              this.infoRow('学号', CURRENT_USER_STUDENT_ID)
              this.line()
              this.infoRow('认证校区', this.campus)
              this.line()
              this.infoRow('认证方式', '学号核验')
            }
            .width('100%')
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            Text('认证信息仅保存在本机，不会上传服务器。')
              .fontSize(12)
              .fontColor(Theme.TEXT_WEAK)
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
