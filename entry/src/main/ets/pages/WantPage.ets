import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { AppStore } from '../service/AppStore';
import { CloudStore } from '../service/CloudStore';
import { DemandInput } from '../service/CloudFlow';
import { buildDemand, extractCategory, mergeWantText, WantForm } from '../service/Extract';
import { DEFAULT_CAMPUS } from '../data/SeedData';
import { NavBar } from '../components/NavBar';
import { Chip } from '../components/Chip';
import { PillButton } from '../components/PillButton';

const CONDITION_CHIPS: string[] = ['全新', '95新', '8成新', '不限'];

/** 求购专区 —— 视觉基准第 4 屏：banner + 我想买 + 预算范围 + 成色 chips + 其他要求 + 绿色发布。 */
@Component
export struct WantPage {
  pathStack: NavPathStack = new NavPathStack();
  @State wantText: string = '';
  @State otherText: string = '';
  @State minText: string = '';
  @State maxText: string = '';
  @State condition: string = '不限';
  @State busy: boolean = false;
  @StorageProp('isLoggedIn') isLoggedIn: boolean = false;
  @StorageProp('offline') offline: boolean = false;

  private mergedText(): string {
    return mergeWantText(this.wantText, this.otherText);
  }

  private async submit(): Promise<void> {
    if (this.busy) {
      return;
    }
    if (this.wantText.trim().length === 0) {
      promptAction.showToast({ message: '请填写想买的内容', duration: 1200 });
      return;
    }
    if (this.offline) {
      promptAction.showToast({ message: '离线模式下不能发布，请联网后重试', duration: 1800 });
      return;
    }
    if (!this.isLoggedIn) {
      promptAction.showToast({ message: '请先登录', duration: 1500 });
      this.pathStack.pushPath({ name: 'login' });
      return;
    }
    const campus = AppStore.get().getCampus();
    const form: WantForm = {
      text: this.wantText,
      other: this.otherText,
      minText: this.minText,
      maxText: this.maxText,
      condition: this.condition,
      campus: campus.length > 0 ? campus : DEFAULT_CAMPUS
    };
    // 复用本地提取逻辑得到结构化字段，发布与匹配口径保持一致
    const demand = buildDemand(form, 'D');
    const input: DemandInput = {
      text: demand.text,
      category: demand.category,
      budget: demand.budget === null ? '' : demand.budget,
      budgetMin: demand.budgetMin === undefined ? 0 : demand.budgetMin,
      condition: demand.condition,
      campus: demand.campus
    };
    this.busy = true;
    const err = await CloudStore.publishDemand(input);
    this.busy = false;
    if (err.length > 0) {
      promptAction.showToast({ message: err, duration: 1800 });
      return;
    }
    const last = AppStore.get().lastDemand();
    AppStorage.setOrCreate('matchDemandId', last === null ? '' : last.id);
    promptAction.showToast({ message: '求购已发布', duration: 1200 });
    this.pathStack.pushPath({ name: 'match' });
  }

  @Builder
  fieldLabel(text: string) {
    Text(text)
      .fontSize(14)
      .fontWeight(FontWeight.Medium)
      .fontColor(Theme.TEXT_MAIN)
  }

  @Builder
  budgetBox(placeholder: string, value: string, onChange: (v: string) => void) {
    TextInput({ placeholder: placeholder, text: value })
      .placeholderColor(Theme.TEXT_WEAK)
      .fontSize(14)
      .type(InputType.Number)
      .backgroundColor(Theme.FILL)
      .borderRadius(Theme.R_CHIP)
      .height(44)
      .layoutWeight(1)
      .onChange(onChange)
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '求购专区', onBack: () => { this.pathStack.pop(); } })
        Scroll() {
          Column({ space: 14 }) {
            // 蓝色 banner + 喇叭插画
            Stack({ alignContent: Alignment.End }) {
              Row() {
                Column({ space: 6 }) {
                  Text('发布求购')
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color.White)
                  Text('让需求被更多人看到')
                    .fontSize(13)
                    .fontColor('rgba(255,255,255,0.92)')
                }
                .alignItems(HorizontalAlign.Start)
                .margin({ left: 16 })
              }
              .width('100%')
              .height('100%')
              .alignItems(VerticalAlign.Center)

              Image($r('app.media.banner_megaphone'))
                .height(104)
                .objectFit(ImageFit.Contain)
                .margin({ right: 10 })
            }
            .width('100%')
            .height(112)
            .borderRadius(Theme.R_BANNER)
            .clip(true)
            .linearGradient({ angle: 90, colors: [[Theme.BANNER_FROM, 0], [Theme.BANNER_TO, 1]] })

            Column({ space: 6 }) {
              this.fieldLabel('我想买...')
              TextArea({ placeholder: '请输入您想购买的商品...', text: this.wantText })
                .placeholderColor(Theme.TEXT_WEAK)
                .fontSize(14)
                .backgroundColor(Theme.FILL)
                .borderRadius(Theme.R_CHIP)
                .height(96)
                .onChange((v: string) => { this.wantText = v; })
              // 06 文档：提取结果展示给用户确认
              Row({ space: 6 }) {
                Text('识别品类：')
                  .fontSize(12)
                  .fontColor(Theme.TEXT_SUB)
                Chip({ label: extractCategory(this.mergedText()) || '未识别（不限品类）' })
              }
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            Column({ space: 6 }) {
              this.fieldLabel('预算范围')
              Row({ space: 8 }) {
                Text('¥')
                  .fontSize(14)
                  .fontColor(Theme.TEXT_SUB)
                this.budgetBox('0', this.minText, (v: string) => { this.minText = v; })
                Text('-')
                  .fontSize(14)
                  .fontColor(Theme.TEXT_WEAK)
                this.budgetBox('10000', this.maxText, (v: string) => { this.maxText = v; })
              }
              .width('100%')
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            Column({ space: 6 }) {
              this.fieldLabel('期望成色')
              Row({ space: 8 }) {
                ForEach(CONDITION_CHIPS, (c: string) => {
                  Chip({ label: c, selected: this.condition === c, onTap: () => { this.condition = c; } })
                }, (c: string) => c)
              }
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            Column({ space: 6 }) {
              this.fieldLabel('其他要求（可选）')
              TextInput({ placeholder: '如：品牌、型号等...', text: this.otherText })
                .placeholderColor(Theme.TEXT_WEAK)
                .fontSize(14)
                .backgroundColor(Theme.FILL)
                .borderRadius(Theme.R_CHIP)
                .height(44)
                .onChange((v: string) => { this.otherText = v; })
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 4, bottom: 16 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)

        Column() {
          PillButton({ label: '发布求购', kind: 'green', onTap: () => { this.submit(); } })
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