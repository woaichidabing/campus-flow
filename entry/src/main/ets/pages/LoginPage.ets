import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { NavBar } from '../components/NavBar';
import { PillButton } from '../components/PillButton';
import { CloudStore } from '../service/CloudStore';
import { checkPhone, checkPassword } from '../service/CloudFlow';

/**
 * 登录页 —— 账号 = 手机号 + 密码。
 * 界面必须标注「演示账号 · 非真实学生认证」（02/08 文档红线），
 * 不得把模拟登录宣传为真实学生身份认证。
 */
@Component
export struct LoginPage {
  pathStack: NavPathStack = new NavPathStack();
  @State phone: string = '';
  @State password: string = '';
  @State error: string = '';
  @State busy: boolean = false;

  private async submit(): Promise<void> {
    if (this.busy) {
      return;
    }
    const phoneError = checkPhone(this.phone);
    if (phoneError.length > 0) {
      this.error = phoneError;
      return;
    }
    const passwordError = checkPassword(this.password);
    if (passwordError.length > 0) {
      this.error = passwordError;
      return;
    }
    this.error = '';
    this.busy = true;
    const err = await CloudStore.login(this.phone.trim(), this.password);
    this.busy = false;
    if (err.length > 0) {
      this.error = err;
      return;
    }
    promptAction.showToast({ message: '登录成功', duration: 1500 });
    this.pathStack.pop();
  }

  private fillDemo(): void {
    this.phone = '13800138000';
    this.password = '123456';
    this.error = '';
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '登录', onBack: () => { this.pathStack.pop(); } })

        Scroll() {
          Column({ space: 16 }) {
            Column({ space: 6 }) {
              Text('欢迎回来')
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_MAIN)
              Text('用手机号登录，查看你的发布、收藏与交易')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding({ left: 16, right: 16, top: 8 })

            Column({ space: 12 }) {
              Column({ space: 6 }) {
                Text('手机号')
                  .fontSize(13)
                  .fontColor(Theme.TEXT_SUB)
                TextInput({ placeholder: '11 位手机号', text: this.phone })
                  .placeholderColor(Theme.TEXT_WEAK)
                  .fontSize(15)
                  .fontColor(Theme.TEXT_MAIN)
                  .caretColor(Theme.PRIMARY)
                  .backgroundColor(Theme.FILL)
                  .borderRadius(Theme.R_CHIP)
                  .height(46)
                  .maxLength(11)
                  .onChange((value: string) => {
                    this.phone = value;
                    this.error = '';
                  })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)

              Column({ space: 6 }) {
                Text('密码')
                  .fontSize(13)
                  .fontColor(Theme.TEXT_SUB)
                TextInput({ placeholder: '至少 6 位', text: this.password })
                  .placeholderColor(Theme.TEXT_WEAK)
                  .fontSize(15)
                  .fontColor(Theme.TEXT_MAIN)
                  .caretColor(Theme.PRIMARY)
                  .backgroundColor(Theme.FILL)
                  .borderRadius(Theme.R_CHIP)
                  .height(46)
                  .type(InputType.Password)
                  .onChange((value: string) => {
                    this.password = value;
                    this.error = '';
                  })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)

              if (this.error.length > 0) {
                Text(this.error)
                  .fontSize(13)
                  .fontColor(Theme.PRICE_RED)
                  .width('100%')
              }

              PillButton({
                label: this.busy ? '登录中…' : '登录',
                kind: this.busy ? 'disabled' : 'primary',
                onTap: () => {
                  this.submit();
                }
              })

              Row({ space: 4 }) {
                Text('还没有账号？')
                  .fontSize(13)
                  .fontColor(Theme.TEXT_SUB)
                Text('去注册')
                  .fontSize(13)
                  .fontColor(Theme.PRIMARY)
                  .onClick(() => {
                    this.pathStack.pushPath({ name: 'register' });
                  })
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            // 演示账号说明：红线要求明确区分模拟状态与真实认证
            Column({ space: 6 }) {
              Text('演示账号 · 非真实学生认证')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.ORANGE)
              Text('手机号 13800138000 · 密码 123456')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
              Text('点此一键填入')
                .fontSize(12)
                .fontColor(Theme.PRIMARY)
                .onClick(() => {
                  this.fillDemo();
                })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(16)
            .backgroundColor(Theme.ORANGE_LIGHT)
            .borderRadius(16)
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
