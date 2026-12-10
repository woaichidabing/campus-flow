import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { CloudStore } from '../service/CloudStore';
import { NavBar } from '../components/NavBar';
import { PillButton } from '../components/PillButton';

/**
 * 设置 —— 关于本应用 + 账号管理 + 数据管理。
 * 参考图未提供该屏，沿用现有卡片范式。
 * 注销与清除都需二次确认；清除只影响当前账号，且清空不恢复。
 */
@Component
export struct SettingsPage {
  pathStack: NavPathStack = new NavPathStack();
  @StorageProp('authVersion') authVersion: number = 0;
  @StorageProp('isLoggedIn') isLoggedIn: boolean = false;
  @StorageProp('currentUserName') userName: string = '';
  @StorageProp('currentUserPhone') userPhone: string = '';
  @State busy: boolean = false;

  private requireLogin(): boolean {
    if (!this.isLoggedIn) {
      promptAction.showToast({ message: '请先登录', duration: 1500 });
      this.pathStack.pushPath({ name: 'login' });
      return false;
    }
    return true;
  }

  private confirmLogout(): void {
    if (!this.requireLogin() || this.busy) {
      return;
    }
    AlertDialog.show({
      title: '退出登录',
      message: '退出后需重新登录才能发布、收藏或发起交易。',
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '退出',
        action: () => {
          this.doLogout();
        }
      }
    });
  }

  private async doLogout(): Promise<void> {
    this.busy = true;
    await CloudStore.logout();
    this.busy = false;
    promptAction.showToast({ message: '已退出登录', duration: 1500 });
  }

  private confirmDeleteAccount(): void {
    if (!this.requireLogin() || this.busy) {
      return;
    }
    AlertDialog.show({
      title: '注销账号',
      message: '将永久删除该账号及其发布的商品、求购、交易与收藏，无法恢复。',
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '注销',
        fontColor: Theme.PRICE_RED,
        action: () => {
          this.doDeleteAccount();
        }
      }
    });
  }

  private async doDeleteAccount(): Promise<void> {
    this.busy = true;
    const err = await CloudStore.deleteAccount();
    this.busy = false;
    if (err.length > 0) {
      promptAction.showToast({ message: err, duration: 2000 });
      return;
    }
    promptAction.showToast({ message: '账号已注销', duration: 1500 });
    this.pathStack.pop();
  }

  private confirmClearData(): void {
    if (!this.requireLogin() || this.busy) {
      return;
    }
    AlertDialog.show({
      title: '清除当前账号数据',
      message: '将删除你发布的商品、求购、参与的交易与收藏，账号保留。此操作不可撤销。',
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
          this.doClearData();
        }
      }
    });
  }

  private async doClearData(): Promise<void> {
    this.busy = true;
    const err = await CloudStore.clearAccountData();
    this.busy = false;
    if (err.length > 0) {
      promptAction.showToast({ message: err, duration: 2000 });
      return;
    }
    promptAction.showToast({ message: '已清除当前账号数据', duration: 1500 });
  }

  @Builder
  actionRow(label: string, desc: string, danger: boolean, onTap: () => void) {
    Column() {
      Row() {
        Text(label)
          .fontSize(15)
          .fontColor(danger ? Theme.PRICE_RED : Theme.TEXT_MAIN)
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
        onTap();
      })

      Text(desc)
        .fontSize(12)
        .fontColor(Theme.TEXT_WEAK)
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 14 })
    }
    .width('100%')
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
              Text('发布闲置、发布求购、智能匹配与交易管理；账号与数据保存在云端，断网时可浏览缓存。')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
              Text('演示账号 · 非真实学生认证')
                .fontSize(12)
                .fontColor(Theme.ORANGE)
            }
            .width('100%')
            .padding(16)
            .alignItems(HorizontalAlign.Start)
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            // 账号
            Column() {
              if (this.isLoggedIn) {
                Column({ space: 4 }) {
                  Text(this.userName)
                    .fontSize(16)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.TEXT_MAIN)
                  Text('手机号：' + this.userPhone)
                    .fontSize(12)
                    .fontColor(Theme.TEXT_SUB)
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
                .padding({ left: 16, right: 16, top: 16, bottom: 8 })

                Row() {
                  Text('退出登录')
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
                  this.confirmLogout();
                })

                Row() {
                  Column()
                    .width('100%')
                    .height(1)
                    .backgroundColor(Theme.DIVIDER)
                }
                .width('100%')
                .padding({ left: 52, right: 16 })

                this.actionRow('注销账号', '永久删除账号及其全部数据，不可恢复', true, () => {
                  this.confirmDeleteAccount();
                })
              } else {
                Column({ space: 12 }) {
                  Text('当前未登录')
                    .fontSize(15)
                    .fontColor(Theme.TEXT_MAIN)
                  Text('登录后可发布闲置、收藏、发起交易与同步数据')
                    .fontSize(12)
                    .fontColor(Theme.TEXT_SUB)
                  PillButton({
                    label: '去登录',
                    kind: 'primary',
                    onTap: () => {
                      this.pathStack.pushPath({ name: 'login' });
                    }
                  })
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
                .padding(16)
              }
            }
            .width('100%')
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            // 数据管理
            Column() {
              this.actionRow('清除当前账号数据', '只清除当前账号的数据，清空不恢复', true, () => {
                this.confirmClearData();
              })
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
