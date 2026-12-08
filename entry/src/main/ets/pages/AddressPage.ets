import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { CampusSpot, DEFAULT_CAMPUS } from '../data/Campus';
import { isSpotListed, meetupSpotLabel, spotsOf } from '../service/CampusFlow';
import { AppStore } from '../service/AppStore';
import { NavBar } from '../components/NavBar';

/**
 * 地址管理 —— 常用面交地点页。
 * 参考图未提供该屏，沿用现有卡片范式：展示当前常用地点 + 本校区推荐地点，点选即设为常用；
 * 交易页「预约面交」输入框会自动预填这里选定的地点。切换校区在校园信息页进行。
 */
@Component
export struct AddressPage {
  pathStack: NavPathStack = new NavPathStack();
  @State campus: string = DEFAULT_CAMPUS;
  @State spots: CampusSpot[] = [];
  /** 已保存的常用地点（空串表示未设置） */
  @State saved: string = '';
  /** 展示值：已保存优先，未设置回落当前校区首个推荐 */
  @State current: string = '';
  /** 切校区（校园信息页）或清除数据后回到本页需重载，否则仍显示旧校区推荐 */
  @StorageProp('campusVersion') @Watch('reload') campusVersion: number = 0;
  @StorageProp('dataVersion') @Watch('reload') dataVersion: number = 0;

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    const c = AppStore.get().getCampus();
    this.campus = c.length > 0 ? c : DEFAULT_CAMPUS;
    this.spots = spotsOf(this.campus);
    this.saved = AppStore.get().getMeetupSpot();
    this.current = meetupSpotLabel(this.saved, this.spots);
  }

  private pick(spot: CampusSpot): void {
    AppStore.get().setMeetupSpot(spot.name);
    this.reload();
    promptAction.showToast({ message: '已设为常用面交地点：' + spot.name, duration: 1200 });
  }

  private toneColor(tone: string): string {
    return tone === 'green' ? Theme.GREEN : Theme.PRIMARY;
  }

  private toneTint(tone: string): string {
    return tone === 'green' ? Theme.GREEN_LIGHT : Theme.PRIMARY_LIGHT;
  }

  // 只读入参、不读 @State；选中态由 ForEach key 指纹保证刷新
  @Builder
  spotRow(spot: CampusSpot, selected: boolean) {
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
          .fontWeight(selected ? FontWeight.Medium : FontWeight.Regular)
          .fontColor(Theme.TEXT_MAIN)
        Text(spot.reason)
          .fontSize(12)
          .fontColor(Theme.TEXT_SUB)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (selected) {
        SymbolGlyph($r('sys.symbol.checkmark_circle_fill'))
          .fontSize(20)
          .fontColor([Theme.PRIMARY])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      } else {
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(12)
          .fontColor([Theme.TEXT_WEAK])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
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
        NavBar({ title: '地址管理', onBack: () => { this.pathStack.pop(); } })

        Scroll() {
          Column({ space: 16 }) {
            // 当前常用面交地点
            Column({ space: 6 }) {
              Text('当前常用面交地点')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
              Text(this.current.length > 0 ? this.current : '未设置')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_MAIN)
              if (this.saved.length > 0 && !isSpotListed(this.saved, this.spots)) {
                Text('来自其他校区，切换校区后可改选本校区地点')
                  .fontSize(12)
                  .fontColor(Theme.ORANGE)
              }
              Text('交易页「预约面交」会自动预填这个地点')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
            }
            .width('100%')
            .padding(16)
            .alignItems(HorizontalAlign.Start)
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            // 本校区推荐地点
            Column() {
              Text(this.campus + ' · 推荐地点')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
                .width('100%')
                .padding({ left: 16, right: 16, top: 14, bottom: 4 })

              ForEach(this.spots, (spot: CampusSpot) => {
                this.spotRow(spot, this.current === spot.name)
              }, (spot: CampusSpot) => spot.name + '|' + (this.current === spot.name ? 'sel' : 'un'))
            }
            .width('100%')
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })

            // 切换校区入口
            Row() {
              Text('想用其他校区的地点？')
                .fontSize(14)
                .fontColor(Theme.TEXT_MAIN)
                .layoutWeight(1)
              Text('去校园信息')
                .fontSize(14)
                .fontColor(Theme.PRIMARY)
              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(12)
                .fontColor([Theme.PRIMARY])
                .renderingStrategy(SymbolRenderingStrategy.SINGLE)
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
            .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })
            .onClick(() => {
              this.pathStack.pushPath({ name: 'campus' });
            })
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
