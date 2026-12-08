import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { AppStore } from '../service/AppStore';
import { NavBar } from '../components/NavBar';

/**
 * 设置 —— 关于本应用 + 清除本地数据。
 * 参考图未提供该屏，沿用现有卡片范式；清除需二次确认，确认后恢复初始示例数据并通知各页面刷新。
 */
@Component
export struct SettingsPage {
  pathStack: NavPathStack = new NavPathStack();

  private confirmReset(): void {
    AlertDialog.show({
      title: '清除本地数据',
      message: '将删除本机保存的商品、收藏、需求、交易与消息，并恢复为初始示例数据。此操作不可撤销。',
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清除',
        fontColor: Theme.PRICE_RED,
        action: () => {
          this.doReset();
        }
      }
    });
  }

  private doReset(): void {
    AppStore.resetToSeed();
    promptAction.showToast({ message: '已清除并恢复初始数据', duration: 1500 });
    this.pathStack.pop();
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '设置', onBack: () => { this.pathStack.pop(); } })

        Scroll() {
          Column({ space: 16 }) {
            // 关于本应用
            Column({ space: 6 }) {
              Text('关于本应用')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
              Text('校园闲置资源智能流转平台')
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT_MAIN)
              Text('版本 1.0.0')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
              Text('发布闲置、发布求购、智能匹配与交易管理；数据均保存在本机。')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
            }
            .width('100%')
            .padding(16)
            .alignItems(HorizontalAlign.Start)
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            // 数据管理
            Column() {
              Row() {
                Text('清除本地数据')
                  .fontSize(15)
                  .fontColor(Theme.PRICE_RED)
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
                this.confirmReset();
              })

              Text('清除后恢复初始示例数据，不可撤销')
                .fontSize(12)
                .fontColor(Theme.TEXT_WEAK)
                .width('100%')
                .padding({ left: 16, right: 16, bottom: 14 })
            }
            .width('100%')
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })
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
