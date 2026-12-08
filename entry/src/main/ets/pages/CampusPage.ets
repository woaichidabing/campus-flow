import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { CampusSpot, DEFAULT_CAMPUS, TONE_GREEN } from '../data/Campus';
import { nextCampusName, spotsOf } from '../service/CampusFlow';
import { AppStore } from '../service/AppStore';
import { NavBar } from '../components/NavBar';

/**
 * 校园信息 —— 视觉基准第 9 屏：校园照片 + 校名/切换校区 + 交易地点推荐三条。
 * 切换校区写回存储并通知首页定位行；点选地点记为常用面交地点（交易页预约时预填）。
 */
@Component
export struct CampusPage {
  pathStack: NavPathStack = new NavPathStack();
  @State campusName: string = DEFAULT_CAMPUS;
  @State spots: CampusSpot[] = [];

  aboutToAppear(): void {
    const saved = AppStore.get().getCampus();
    this.campusName = saved.length > 0 ? saved : DEFAULT_CAMPUS;
    this.spots = spotsOf(this.campusName);
  }

  private photoOf(name: string): Resource {
    return name === '清华大学' ? $r('app.media.campus_thu') : $r('app.media.campus_pku');
  }

  private toneColor(tone: string): string {
    return tone === TONE_GREEN ? Theme.GREEN : Theme.PRIMARY;
  }

  private toneTint(tone: string): string {
    return tone === TONE_GREEN ? Theme.GREEN_LIGHT : Theme.PRIMARY_LIGHT;
  }

  private switchCampus(): void {
    const next = nextCampusName(this.campusName);
    AppStore.get().setCampus(next);
    AppStore.bumpCampus();
    this.campusName = next;
    this.spots = spotsOf(next);
    promptAction.showToast({ message: '已切换到：' + next, duration: 1200 });
  }

  private pick(spot: CampusSpot): void {
    AppStore.get().setMeetupSpot(spot.name);
    // 通知地址管理页等监听校区/地点的页面刷新，否则从本页返回后仍显示旧地点
    AppStore.bumpCampus();
    promptAction.showToast({ message: '已设为常用面交地点：' + spot.name, duration: 1200 });
  }

  // 只读入参、不读 @State，可安全用带参 builder
  @Builder
  spotRow(spot: CampusSpot) {
    Row({ space: 12 }) {
      Column() {
        SymbolGlyph($r('sys.symbol.local_fill'))
          .fontSize(20)
          .fontColor([this.toneColor(spot.tone)])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
      .width(40)
      .height(40)
      .borderRadius(12)
      .backgroundColor(this.toneTint(spot.tone))
      .justifyContent(FlexAlign.Center)

      Column({ space: 2 }) {
        Text(spot.name)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT_MAIN)
        Text('（' + spot.reason + '）')
          .fontSize(12)
          .fontColor(Theme.TEXT_SUB)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(12)
        .fontColor([Theme.TEXT_WEAK])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .onClick(() => {
      this.pick(spot);
    })
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '校园信息', onBack: () => { this.pathStack.pop(); } })

        Scroll() {
          Column({ space: Theme.SECTION_GAP }) {
            // 校园照片 + 校名行（同一张白卡，照片在上）
            Column() {
              Image(this.photoOf(this.campusName))
                .width('100%')
                .aspectRatio(2.2)
                .objectFit(ImageFit.Cover)

              Row() {
                Text(this.campusName)
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT_MAIN)
                Blank()
                Text('切换校区')
                  .fontSize(13)
                  .fontColor(Theme.TEXT_SUB)
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(12)
                  .fontColor([Theme.TEXT_WEAK])
                  .renderingStrategy(SymbolRenderingStrategy.SINGLE)
                  .margin({ left: 2 })
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 14, bottom: 14 })
              .onClick(() => {
                this.switchCampus();
              })
            }
            .width('100%')
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .clip(true)

            // 交易地点推荐
            Column() {
              Text('交易地点推荐')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_MAIN)
                .width('100%')
                .padding({ left: 16, right: 16, top: 16, bottom: 4 })

              ForEach(this.spots, (spot: CampusSpot, index: number) => {
                this.spotRow(spot)
                if (index < this.spots.length - 1) {
                  Divider()
                    .color(Theme.DIVIDER)
                    .margin({ left: 68, right: 16 })
                }
              }, (spot: CampusSpot) => this.campusName + '-' + spot.name)
            }
            .width('100%')
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .padding({ bottom: 6 })
          }
          .width('100%')
          .padding({ left: Theme.PAGE_GAP, right: Theme.PAGE_GAP, top: 8, bottom: 24 })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor(Theme.BG)
  }
}
