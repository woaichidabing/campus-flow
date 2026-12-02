import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { Listing } from '../model/Listing';
import { AppStore } from '../service/AppStore';
import { CURRENT_USER_ID, DEFAULT_CAMPUS, DEFAULT_MEETUP } from '../data/SeedData';
import { NavBar } from '../components/NavBar';
import { FormRow } from '../components/FormRow';
import { PillButton } from '../components/PillButton';

const CATEGORIES: string[] = ['电子产品', '学习用品', '生活用品', '其他'];
const CONDITIONS: string[] = ['全新', '95新', '9成新', '8成新', '7成新及以下'];

/** 发布闲置 —— 视觉基准第 3 屏：上传区 + 表单 + 底部发布。 */
@Component
export struct PublishPage {
  pathStack: NavPathStack = new NavPathStack();
  @State titleText: string = '';
  @State priceText: string = '';
  @State descText: string = '';
  @State category: string = '';
  @State condition: string = '';

  private pick(range: string[], current: string, onPick: (v: string) => void): void {
    TextPickerDialog.show({
      range: range,
      selected: Math.max(0, range.indexOf(current)),
      onAccept: (res: TextPickerResult) => {
        const v = res.value;
        if (typeof v === 'string') {
          onPick(v);
        }
      }
    });
  }

  private submit(): void {
    const price = Number(this.priceText);
    if (this.titleText.trim().length === 0) {
      promptAction.showToast({ message: '请填写商品标题', duration: 1200 });
      return;
    }
    if (this.priceText.length === 0 || isNaN(price) || price <= 0) {
      promptAction.showToast({ message: '请填写正确的价格', duration: 1200 });
      return;
    }
    if (this.category.length === 0 || this.condition.length === 0) {
      promptAction.showToast({ message: '请选择分类和成色', duration: 1200 });
      return;
    }
    const item: Listing = {
      id: 'L' + Date.now().toString(),
      title: this.titleText.trim(),
      category: this.category,
      price: price,
      description: this.descText.trim().length > 0 ? this.descText.trim() : '卖家很懒，什么都没写。',
      condition: this.condition,
      campus: DEFAULT_CAMPUS,
      meetupLocation: DEFAULT_MEETUP,
      sellerId: CURRENT_USER_ID,
      images: [],
      createdAt: '刚刚',
      status: '在售'
    };
    AppStore.get().addListing(item);
    AppStore.bump();
    promptAction.showToast({ message: '发布成功', duration: 1200 });
    this.pathStack.pop();
  }

  @Builder
  fieldLabel(text: string) {
    Text(text)
      .fontSize(14)
      .fontWeight(FontWeight.Medium)
      .fontColor(Theme.TEXT_MAIN)
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '发布闲置', onBack: () => { this.pathStack.pop(); } })
        Scroll() {
          Column({ space: 12 }) {
            // 虚线上传区
            Column({ space: 8 }) {
              SymbolGlyph($r('sys.symbol.camera'))
                .fontSize(28)
                .fontColor([Theme.PRIMARY])
                .renderingStrategy(SymbolRenderingStrategy.SINGLE)
              Text('添加图片')
                .fontSize(14)
                .fontColor(Theme.TEXT_MAIN)
              Text('（最多9张）')
                .fontSize(11)
                .fontColor(Theme.TEXT_WEAK)
            }
            .width('100%')
            .height(120)
            .justifyContent(FlexAlign.Center)
            .borderRadius(Theme.R_CARD)
            .backgroundColor('#F7FAFF')
            .border({ width: 1, color: '#C9D8F2', style: BorderStyle.Dashed })
            .onClick(() => {
              promptAction.showToast({ message: '图片上传后续开发', duration: 1200 });
            })

            Column({ space: 4 }) {
              this.fieldLabel('商品标题')
              TextInput({ placeholder: '请输入商品标题...', text: this.titleText })
                .placeholderColor(Theme.TEXT_WEAK)
                .fontSize(14)
                .backgroundColor(Theme.FILL)
                .borderRadius(Theme.R_CHIP)
                .height(44)
                .onChange((v: string) => { this.titleText = v; })
              Divider().color(Theme.DIVIDER)
              FormRow({ label: '商品分类', value: this.category, onTap: () => {
                this.pick(CATEGORIES, this.category, (v: string) => { this.category = v; });
              } })
              Divider().color(Theme.DIVIDER)
              FormRow({ label: '商品成色', value: this.condition, onTap: () => {
                this.pick(CONDITIONS, this.condition, (v: string) => { this.condition = v; });
              } })
              Divider().color(Theme.DIVIDER)
              this.fieldLabel('期望价格')
              Row({ space: 6 }) {
                TextInput({ placeholder: '请输入价格', text: this.priceText })
                  .placeholderColor(Theme.TEXT_WEAK)
                  .fontSize(14)
                  .type(InputType.Number)
                  .backgroundColor(Theme.FILL)
                  .borderRadius(Theme.R_CHIP)
                  .height(44)
                  .layoutWeight(1)
                  .onChange((v: string) => { this.priceText = v; })
                Text('元')
                  .fontSize(14)
                  .fontColor(Theme.TEXT_SUB)
              }.width('100%')
              Divider().color(Theme.DIVIDER)
              this.fieldLabel('更多描述（可选）')
              TextArea({ placeholder: '请输入商品详细描述...', text: this.descText })
                .placeholderColor(Theme.TEXT_WEAK)
                .fontSize(14)
                .backgroundColor(Theme.FILL)
                .borderRadius(Theme.R_CHIP)
                .height(96)
                .onChange((v: string) => { this.descText = v; })
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')
            .padding(16)
            .backgroundColor(Theme.CARD)
            .borderRadius(Theme.R_BANNER)
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 16 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)

        Column() {
          PillButton({ label: '发布', kind: 'primary', onTap: () => { this.submit(); } })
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