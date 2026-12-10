import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { NavBar } from '../components/NavBar';
import { PillButton } from '../components/PillButton';
import { CloudStore } from '../service/CloudStore';
import { checkPhone, checkName, checkPassword } from '../service/CloudFlow';

/**
 * 注册页 —— 账号 = 手机号 + 姓名 + 密码。
 * 按口径不做确认密码、不做协议勾选；注册成功云端直接返回令牌，落到登录态并回到上一页。
 * 界面同样标注「演示账号 · 非真实学生认证」（02/08 文档红线）。
 */
@Component
export struct RegisterPage {
  pathStack: NavPathStack = new NavPathStack();
  @State phone: string = '';
  @State name: string = '';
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
    const nameError = checkName(this.name);
    if (nameError.length > 0) {
      this.error = nameError;
      return;
    }
    const passwordError = checkPassword(this.password);
    if (passwordError.length > 0) {
      this.error = passwordError;
      return;
    }
    this.error = '';
    this.busy = true;
    const err = await CloudStore.register(this.phone.trim(), this.name.trim(), this.password);
    this.busy = false;
    if (err.length > 0) {
      this.error = err;
      return;
    }
    promptAction.showToast({ message: '注册成功，已自动登录', duration: 1500 });
    // 注册页与登录页都退掉，回到发起登录的页面
    this.pathStack.pop();
    this.pathStack.pop();
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '注册', onBack: () => { this.pathStack.pop(); } })

        Scroll() {
          Column({ space: 16 }) {
            Column({ space: 6 }) {
              Text('创建账号')
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_MAIN)
              Text('注册后即可发布闲置、收藏与发起交易')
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
                Text('姓名')
                  .fontSize(13)
                  .fontColor(Theme.TEXT_SUB)
                TextInput({ placeholder: '展示给其他同学的名字', text: this.name })
                  .placeholderColor(Theme.TEXT_WEAK)
                  .fontSize(15)
                  .fontColor(Theme.TEXT_MAIN)
                  .caretColor(Theme.PRIMARY)
                  .backgroundColor(Theme.FILL)
                  .borderRadius(Theme.R_CHIP)
                  .height(46)
                  .maxLength(10)
                  .onChange((value: string) => {
                    this.name = value;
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
                label: this.busy ? '注册中…' : '注册并登录',
                kind: this.busy ? 'disabled' : 'primary',
                onTap: () => {
                  this.submit();
                }
              })
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            Column({ space: 6 }) {
              Text('演示账号 · 非真实学生认证')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.ORANGE)
              Text('本平台账号仅用于演示，不接入学校官方身份认证；密码在云端加盐加密保存。')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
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
