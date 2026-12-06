import { Theme } from '../common/Theme';
import { AppStore } from '../service/AppStore';
import {
  statsOf, StatsSummary, CategoryStat, TrendData,
  RANGES, RANGE_WEEK, RANGE_MONTH, RANGE_YEAR, CO2_PER_TRADE_KG
} from '../service/Stats';
import { NavBar } from '../components/NavBar';

interface CatIcon {
  icon: Resource;
  color: string;
  tint: string;
}

/** 品类图标按名称映射，避免依赖数组下标与品类顺序一致。 */
const CAT_ICONS: Record<string, CatIcon> = {
  '电子产品': { icon: $r('sys.symbol.computer'), color: Theme.PRIMARY, tint: Theme.PRIMARY_LIGHT },
  '学习用品': { icon: $r('sys.symbol.book'), color: Theme.PRIMARY, tint: Theme.PRIMARY_LIGHT },
  '生活用品': { icon: $r('sys.symbol.bag_fill'), color: Theme.GREEN, tint: Theme.GREEN_LIGHT },
  '其他': { icon: $r('sys.symbol.ellipsis_circle'), color: Theme.ORANGE, tint: Theme.ORANGE_LIGHT }
};

const FALLBACK_ICON: CatIcon = {
  icon: $r('sys.symbol.ellipsis_circle'),
  color: Theme.ORANGE,
  tint: Theme.ORANGE_LIGHT
};

/**
 * 数据统计 —— 视觉基准第 10 屏：分段（本周/本月/本年）+ 两指标卡 + 交易趋势折线 + 热门品类。
 * 数字全部来自本地真实交易数据（service/Stats 纯函数计算），不含写死的示意值。
 */
@Component
export struct StatsPage {
  pathStack: NavPathStack = new NavPathStack();
  @State range: number = 0;
  @State total: number = 0;
  @State carbonKg: number = 0;
  @State growth: number | null = null;
  @State categories: CategoryStat[] = [];
  private trend: TrendData = { labels: [], values: [] };
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private canvasReady: boolean = false;

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    const s: StatsSummary = statsOf(
      AppStore.get().listTrades(),
      AppStore.get().listListings(),
      RANGES[this.range],
      new Date()
    );
    this.total = s.total;
    this.carbonKg = s.carbonKg;
    this.growth = s.growth;
    this.categories = s.categories;
    this.trend = s.trend;
    this.draw();
  }

  /** 环比文案：上期无数据时显示「—」，不编造百分比。 */
  private growthText(): string {
    if (this.growth === null) {
      return '较上期 —';
    }
    return (this.growth >= 0 ? '↑ ' : '↓ ') + Math.abs(this.growth).toString() + '%';
  }

  private pointX(index: number, count: number, plotW: number, padLeft: number): number {
    return padLeft + (count === 1 ? plotW / 2 : plotW * index / (count - 1));
  }

  private pointY(value: number, max: number, plotH: number, padTop: number): number {
    return padTop + plotH * (1 - value / max);
  }

  private iconOf(category: string): CatIcon {
    return CAT_ICONS[category] ?? FALLBACK_ICON;
  }

  private draw(): void {
    if (!this.canvasReady) {
      return;
    }
    const ctx = this.ctx;
    const w = ctx.width;
    const h = ctx.height;
    ctx.clearRect(0, 0, w, h);

    const padLeft = 34;
    const padRight = 12;
    const padTop = 14;
    const padBottom = 26;
    const plotW = w - padLeft - padRight;
    const plotH = h - padTop - padBottom;
    const values = this.trend.values;
    const labels = this.trend.labels;
    const count = values.length;
    if (count === 0) {
      return;
    }

    // 纵轴上限取偶数，保证中间刻度是整数；空数据给 2 也能画出平线
    let max = 0;
    for (let i = 0; i < count; i++) {
      if (values[i] > max) {
        max = values[i];
      }
    }
    if (max === 0) {
      max = 2;
    }
    if (max % 2 === 1) {
      max = max + 1;
    }

    const ticks: number[] = [0, max / 2, max];
    for (let i = 0; i < ticks.length; i++) {
      const y = padTop + plotH * (1 - ticks[i] / max);
      ctx.strokeStyle = Theme.DIVIDER;
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(padLeft, y);
      ctx.lineTo(w - padRight, y);
      ctx.stroke();
      ctx.fillStyle = Theme.TEXT_WEAK;
      ctx.font = '11vp sans-serif';
      ctx.textAlign = 'right';
      ctx.fillText(ticks[i].toString(), padLeft - 6, y + 4);
    }

    ctx.textAlign = 'center';
    ctx.fillStyle = Theme.TEXT_WEAK;
    for (let i = 0; i < count; i++) {
      // 点多时隔位显示避免标签互相压住：本年 12 个点保留奇数位，末月（当前周期）自然在内
      if (count > 8 && i % 2 === 0) {
        continue;
      }
      ctx.fillText(labels[i], this.pointX(i, count, plotW, padLeft), h - 8);
    }

    const baseY = padTop + plotH;
    // 浅蓝面积填充（与 Theme.PRIMARY #3478F6 同色，带透明度）
    const grad = ctx.createLinearGradient(0, padTop, 0, baseY);
    grad.addColorStop(0, 'rgba(52,120,246,0.20)');
    grad.addColorStop(1, 'rgba(52,120,246,0.02)');
    ctx.beginPath();
    for (let i = 0; i < count; i++) {
      const x = this.pointX(i, count, plotW, padLeft);
      const y = this.pointY(values[i], max, plotH, padTop);
      if (i === 0) {
        ctx.moveTo(x, y);
      } else {
        ctx.lineTo(x, y);
      }
    }
    ctx.lineTo(this.pointX(count - 1, count, plotW, padLeft), baseY);
    ctx.lineTo(padLeft, baseY);
    ctx.closePath();
    ctx.fillStyle = grad;
    ctx.fill();

    // 折线
    ctx.strokeStyle = Theme.PRIMARY;
    ctx.lineWidth = 2;
    ctx.beginPath();
    for (let i = 0; i < count; i++) {
      const x = this.pointX(i, count, plotW, padLeft);
      const y = this.pointY(values[i], max, plotH, padTop);
      if (i === 0) {
        ctx.moveTo(x, y);
      } else {
        ctx.lineTo(x, y);
      }
    }
    ctx.stroke();

    // 数据点
    ctx.fillStyle = Theme.PRIMARY;
    for (let i = 0; i < count; i++) {
      const x = this.pointX(i, count, plotW, padLeft);
      const y = this.pointY(values[i], max, plotH, padTop);
      ctx.beginPath();
      ctx.arc(x, y, 3, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  // 只读入参、不读 @State，可安全用带参 builder
  @Builder
  categoryCell(cat: CategoryStat) {
    Column({ space: 6 }) {
      Column() {
        SymbolGlyph(this.iconOf(cat.category).icon)
          .fontSize(22)
          .fontColor([this.iconOf(cat.category).color])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
      .width(48)
      .height(48)
      .borderRadius(24)
      .backgroundColor(this.iconOf(cat.category).tint)
      .justifyContent(FlexAlign.Center)

      Text(cat.category)
        .fontSize(13)
        .fontColor(Theme.TEXT_MAIN)
      Text(cat.count.toString() + ' 笔')
        .fontSize(11)
        .fontColor(Theme.TEXT_SUB)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: '数据统计', onBack: () => { this.pathStack.pop(); } })

        Scroll() {
          Column({ space: Theme.SECTION_GAP }) {
            // 分段控件：浅底胶囊 + 选中项蓝色下划线
            Row() {
              Column({ space: 6 }) {
                Text(RANGE_WEEK)
                  .fontSize(15)
                  .fontWeight(this.range === 0 ? FontWeight.Medium : FontWeight.Regular)
                  .fontColor(this.range === 0 ? Theme.PRIMARY : Theme.TEXT_SUB)
                Column()
                  .width(28)
                  .height(2)
                  .borderRadius(1)
                  .backgroundColor(this.range === 0 ? Theme.PRIMARY : Color.Transparent)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)
              .onClick(() => {
                this.range = 0;
                this.reload();
              })

              Column({ space: 6 }) {
                Text(RANGE_MONTH)
                  .fontSize(15)
                  .fontWeight(this.range === 1 ? FontWeight.Medium : FontWeight.Regular)
                  .fontColor(this.range === 1 ? Theme.PRIMARY : Theme.TEXT_SUB)
                Column()
                  .width(28)
                  .height(2)
                  .borderRadius(1)
                  .backgroundColor(this.range === 1 ? Theme.PRIMARY : Color.Transparent)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)
              .onClick(() => {
                this.range = 1;
                this.reload();
              })

              Column({ space: 6 }) {
                Text(RANGE_YEAR)
                  .fontSize(15)
                  .fontWeight(this.range === 2 ? FontWeight.Medium : FontWeight.Regular)
                  .fontColor(this.range === 2 ? Theme.PRIMARY : Theme.TEXT_SUB)
                Column()
                  .width(28)
                  .height(2)
                  .borderRadius(1)
                  .backgroundColor(this.range === 2 ? Theme.PRIMARY : Color.Transparent)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)
              .onClick(() => {
                this.range = 2;
                this.reload();
              })
            }
            .width('100%')
            .height(46)
            .padding({ left: 12, right: 12 })
            .backgroundColor(Theme.FILL)
            .borderRadius(Theme.R_PILL)

            // 两指标卡
            Row({ space: 12 }) {
              Column({ space: 6 }) {
                Text('交易总量')
                  .fontSize(13)
                  .fontColor(Theme.TEXT_SUB)
                Text(this.total.toString())
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT_MAIN)
                Text(this.growthText())
                  .fontSize(12)
                  .fontColor(Theme.TEXT_SUB)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              .padding(16)
              .backgroundColor(Theme.PRIMARY_LIGHT)
              .borderRadius(16)

              Column({ space: 6 }) {
                Text('环保减排')
                  .fontSize(13)
                  .fontColor(Theme.TEXT_SUB)
                Row({ space: 2 }) {
                  Text(this.carbonKg.toString())
                    .fontSize(28)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.TEXT_MAIN)
                  Text('kg')
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.TEXT_MAIN)
                    .margin({ bottom: 3 })
                }
                .alignItems(VerticalAlign.Bottom)

                Text(this.growthText())
                  .fontSize(12)
                  .fontColor(Theme.TEXT_SUB)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              .padding(16)
              .backgroundColor(Theme.GREEN_LIGHT)
              .borderRadius(16)
            }
            .width('100%')

            // 交易趋势折线
            Column({ space: 8 }) {
              Text('交易趋势')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_MAIN)
                .width('100%')

              Canvas(this.ctx)
                .width('100%')
                .height(180)
                .onReady(() => {
                  this.canvasReady = true;
                  this.draw();
                })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 16, bottom: 12 })
            .backgroundColor(Theme.CARD)
            .borderRadius(16)

            // 热门品类
            Column({ space: 12 }) {
              Text('热门品类')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT_MAIN)
                .width('100%')

              Row({ space: 8 }) {
                ForEach(this.categories, (cat: CategoryStat) => {
                  this.categoryCell(cat)
                }, (cat: CategoryStat) => cat.category + '-' + cat.count.toString())
              }
              .width('100%')

              Text('减排按每笔已完成交易 ' + CO2_PER_TRADE_KG.toString() + 'kg 估算')
                .fontSize(11)
                .fontColor(Theme.TEXT_WEAK)
                .width('100%')
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 16, bottom: 16 })
            .backgroundColor(Theme.CARD)
            .borderRadius(16)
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
