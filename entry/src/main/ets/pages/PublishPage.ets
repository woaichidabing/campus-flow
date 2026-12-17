import { promptAction } from '@kit.ArkUI';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo as fs, fileUri } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { Theme } from '../common/Theme';
import { AppStore } from '../service/AppStore';
import { CloudStore, UploadOutcome } from '../service/CloudStore';
import { ListingInput, imageExtOf, checkImageBytes } from '../service/CloudFlow';
import { appendImages, removeImageAt, MAX_IMAGES } from '../service/PublishFlow';
import { DEFAULT_CAMPUS, DEFAULT_MEETUP } from '../data/SeedData';
import { CATEGORIES } from '../data/Categories';
import { NavBar } from '../components/NavBar';
import { FormRow } from '../components/FormRow';
import { PillButton } from '../components/PillButton';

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
  /** 已选图片的本地 URI（复制到应用沙箱，重启后仍可读） */
  @State images: string[] = [];
  @State busy: boolean = false;
  /** 提交阶段文案：上传第几张图 / 发布中，显示在底部按钮上 */
  @State stageText: string = '';
  @StorageProp('isLoggedIn') isLoggedIn: boolean = false;
  @StorageProp('offline') offline: boolean = false;

  /** 打开系统相册选图：选中后复制到应用沙箱 filesDir，避免临时授权 URI 失效。 */
  private async pickImages(): Promise<void> {
    const room = MAX_IMAGES - this.images.length;
    if (room <= 0) {
      promptAction.showToast({ message: '最多只能添加 ' + MAX_IMAGES + ' 张', duration: 1500 });
      return;
    }
    try {
      const opt = new photoAccessHelper.PhotoSelectOptions();
      opt.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      opt.maxSelectNumber = room;
      const picker = new photoAccessHelper.PhotoViewPicker();
      const res = await picker.select(opt);
      const uris: string[] = res.photoUris;
      if (uris.length === 0) {
        return;
      }
      const ctx = getContext(this) as common.UIAbilityContext;
      const saved: string[] = [];
      for (let i = 0; i < uris.length; i++) {
        const dest = ctx.filesDir + '/pub_' + Date.now().toString() + '_' + i.toString() + '.jpg';
        const file = fs.openSync(uris[i], fs.OpenMode.READ_ONLY);
        try {
          fs.copyFileSync(file.fd, dest);
        } finally {
          fs.closeSync(file);
        }
        saved.push(fileUri.getUriFromPath(dest));
      }
      this.images = appendImages(this.images, saved, MAX_IMAGES);
    } catch (e) {
      promptAction.showToast({ message: '选图失败，请重试', duration: 1500 });
    }
  }

  private removeImage(index: number): void {
    this.images = removeImageAt(this.images, index);
  }

  /** 把应用沙箱里的一张图读成 base64 并上传云存储，返回公网地址或错误文案。 */
  private async uploadOne(uri: string): Promise<UploadOutcome> {
    try {
      const path = new fileUri.FileUri(uri).path;
      const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
      try {
        const size = fs.statSync(file.fd).size;
        const tooBig = checkImageBytes(size);
        if (tooBig.length > 0) {
          return { url: '', error: tooBig };
        }
        const buf = new ArrayBuffer(size);
        fs.readSync(file.fd, buf);
        const base64 = new util.Base64Helper().encodeToStringSync(new Uint8Array(buf));
        return await CloudStore.uploadImage(base64, imageExtOf(uri));
      } finally {
        fs.closeSync(file);
      }
    } catch (e) {
      return { url: '', error: '图片读取失败，请重新选择' };
    }
  }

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

  private async submit(): Promise<void> {
    if (this.busy) {
      return;
    }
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
    if (this.offline) {
      promptAction.showToast({ message: '离线模式下不能发布，请联网后重试', duration: 1800 });
      return;
    }
    if (!this.isLoggedIn) {
      promptAction.showToast({ message: '请先登录', duration: 1500 });
      this.pathStack.pushPath({ name: 'login' });
      return;
    }
    this.busy = true;
    // 图片先上传云存储拿公网地址，再随商品一起发布；任一失败中止发布，不发半成品数据
    const urls: string[] = [];
    for (let i = 0; i < this.images.length; i++) {
      this.stageText = '上传图片 ' + (i + 1).toString() + '/' + this.images.length.toString() + '…';
      const out = await this.uploadOne(this.images[i]);
      if (out.error.length > 0) {
        this.busy = false;
        this.stageText = '';
        promptAction.showToast({ message: out.error, duration: 1800 });
        return;
      }
      urls.push(out.url);
    }
    this.stageText = '发布中…';
    const campus = AppStore.get().getCampus();
    const meetup = AppStore.get().getMeetupSpot();
    const input: ListingInput = {
      title: this.titleText.trim(),
      category: this.category,
      price: price,
      description: this.descText.trim().length > 0 ? this.descText.trim() : '卖家很懒，什么都没写。',
      condition: this.condition,
      campus: campus.length > 0 ? campus : DEFAULT_CAMPUS,
      meetupLocation: meetup.length > 0 ? meetup : DEFAULT_MEETUP,
      images: urls
    };
    const err = await CloudStore.publishListing(input);
    this.busy = false;
    this.stageText = '';
    if (err.length > 0) {
      promptAction.showToast({ message: err, duration: 1800 });
      return;
    }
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
            // 虚线上传区：无图时是入口，有图时是缩略图行（点缩略图移除、点「+」继续添加）
            Column({ space: 8 }) {
              if (this.images.length === 0) {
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
              } else {
                Scroll() {
                  Row({ space: 8 }) {
                    ForEach(this.images, (uri: string, index: number) => {
                      Image(uri)
                        .width(88)
                        .height(88)
                        .borderRadius(Theme.R_CHIP)
                        .objectFit(ImageFit.Cover)
                        .onClick(() => {
                          this.removeImage(index);
                        })
                    }, (uri: string) => uri)
                    if (this.images.length < MAX_IMAGES) {
                      Column() {
                        SymbolGlyph($r('sys.symbol.plus'))
                          .fontSize(22)
                          .fontColor([Theme.TEXT_WEAK])
                          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
                      }
                      .width(88)
                      .height(88)
                      .borderRadius(Theme.R_CHIP)
                      .backgroundColor(Theme.FILL)
                      .justifyContent(FlexAlign.Center)
                      .onClick(() => {
                        this.pickImages();
                      })
                    }
                  }
                }
                .scrollable(ScrollDirection.Horizontal)
                .scrollBar(BarState.Off)
                .width('100%')

                Text('已选 ' + this.images.length + ' 张 · 点图片可移除')
                  .fontSize(11)
                  .fontColor(Theme.TEXT_WEAK)
              }
            }
            .width('100%')
            .height(120)
            .justifyContent(FlexAlign.Center)
            .borderRadius(Theme.R_CARD)
            .backgroundColor('#F7FAFF')
            .border({ width: 1, color: '#C9D8F2', style: BorderStyle.Dashed })
            .onClick(() => {
              if (this.images.length === 0) {
                this.pickImages();
              }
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
          PillButton({
            label: this.busy ? (this.stageText.length > 0 ? this.stageText : '发布中…') : '发布',
            kind: this.busy ? 'disabled' : 'primary',
            onTap: () => { this.submit(); }
          })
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