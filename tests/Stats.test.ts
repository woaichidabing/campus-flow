import {
  statsOf, tradeDate, rangeStart, rangeEnd, prevRange,
  RANGE_WEEK, RANGE_MONTH, RANGE_YEAR, RANGES, CO2_PER_TRADE_KG
} from '../entry/src/main/ets/service/Stats';
import { Trade } from '../entry/src/main/ets/model/Trade';
import { Listing } from '../entry/src/main/ets/model/Listing';

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

// 固定「现在」：2026-12-06（周日）15:00，本周为 11-30(周一) ~ 12-06(周日)
const NOW = new Date(2026, 11, 6, 15, 0);

function trade(id: string, time: string, status: string, listingId: string): Trade {
  return {
    id: id,
    listingId: listingId,
    title: id,
    price: 100,
    status: status,
    steps: [{ label: '发布商品', time: time, note: '', state: 'done' }]
  };
}

function listing(id: string, category: string): Listing {
  return {
    id: id,
    title: id,
    category: category,
    price: 100,
    description: '',
    condition: '95新',
    campus: '北京大学',
    meetupLocation: '图书馆门口',
    sellerId: 'U002',
    images: [],
    createdAt: '2026-12-01 10:00',
    status: '在售'
  };
}

const LISTINGS: Listing[] = [
  listing('L1', '电子产品'),
  listing('L2', '学习用品'),
  listing('L3', '生活用品'),
  listing('L4', '电子产品')
];

const T_A = trade('TA', '12-06 14:22', '进行中', 'L1');   // 本周周日
const T_B = trade('TB', '12-05 09:00', '已完成', 'L2');   // 本周周六
const T_C = trade('TC', '11-25 10:00', '已完成', 'L3');   // 上周
const T_D = trade('TD', '04-15 10:20', '已完成', 'L4');   // 本年 4 月
const T_E = trade('TE', '12-01 08:00', '已完成', 'LX');   // 本月 1 日，商品已不存在
const ALL: Trade[] = [T_A, T_B, T_C, T_D, T_E];

// 分段顺序与参考图一致：本周 / 本月 / 本年
ok(RANGES.length === 3 && RANGES[0] === RANGE_WEEK && RANGES[1] === RANGE_MONTH && RANGES[2] === RANGE_YEAR, '三个分段顺序');

// 交易时间解析：取第一步「发布商品」时间，按给定年份补全
const d1 = tradeDate(T_A, 2026);
ok(d1 !== null && d1!.getFullYear() === 2026 && d1!.getMonth() === 11 && d1!.getDate() === 6, '解析 12-06');
ok(d1 !== null && d1!.getHours() === 14 && d1!.getMinutes() === 22, '解析时分');
ok(tradeDate(trade('TX', '', '进行中', 'L1'), 2026) === null, '空时间返回 null');
ok(tradeDate(trade('TX', '2026-12-06 14:22', '进行中', 'L1'), 2026) === null, '非法格式返回 null');
ok(tradeDate({ id: 'TY', listingId: 'L1', title: 't', price: 1, status: '进行中', steps: [] }, 2026) === null, '无步骤返回 null');

// 范围边界：本周以周一为起点
const wStart = rangeStart(RANGE_WEEK, NOW);
const wEnd = rangeEnd(RANGE_WEEK, NOW);
ok(wStart.getMonth() === 10 && wStart.getDate() === 30 && wStart.getHours() === 0, '本周起点为 11-30 00:00');
ok(wEnd.getMonth() === 11 && wEnd.getDate() === 6 && wEnd.getHours() === 23, '本周终点为 12-06 23:59');
ok(rangeStart(RANGE_MONTH, NOW).getDate() === 1 && rangeStart(RANGE_MONTH, NOW).getMonth() === 11, '本月起点 12-01');
ok(rangeEnd(RANGE_MONTH, NOW).getMonth() === 11 && rangeEnd(RANGE_MONTH, NOW).getDate() === 31, '本月终点 12-31');
ok(rangeStart(RANGE_YEAR, NOW).getMonth() === 0 && rangeStart(RANGE_YEAR, NOW).getDate() === 1, '本年起点 01-01');

// 上一周期：紧邻的等长区间
const pw = prevRange(RANGE_WEEK, NOW);
ok(pw.start.getMonth() === 10 && pw.start.getDate() === 23, '上周起点 11-23');
ok(pw.end.getMonth() === 10 && pw.end.getDate() === 29, '上周终点 11-29');
const pm = prevRange(RANGE_MONTH, NOW);
ok(pm.start.getMonth() === 10 && pm.start.getDate() === 1, '上月起点 11-01');
ok(pm.end.getMonth() === 10 && pm.end.getDate() === 30, '上月终点 11-30');
const py = prevRange(RANGE_YEAR, NOW);
ok(py.start.getFullYear() === 2025 && py.end.getFullYear() === 2025, '去年整年');

// 本周：3 条（12-01/12-05/12-06），其中已完成 2 条；上周 1 条 → 环比 +200%
const w = statsOf(ALL, LISTINGS, RANGE_WEEK, NOW);
ok(w.total === 3, '本周交易总量 3');
ok(w.done === 2, '本周已完成 2');
ok(w.growth === 200, '本周环比 +200%');
ok(w.carbonKg === Math.round(2 * CO2_PER_TRADE_KG * 10) / 10, '本周减排 = 已完成 × 系数');
ok(w.trend.labels.length === 7 && w.trend.values.length === 7, '本周 7 个桶');
ok(w.trend.labels[0] === '周一' && w.trend.labels[6] === '周日', '本周标签为周一到周日');
ok(w.trend.values.join(',') === '0,1,0,0,0,1,1', '本周每日分布');
ok(w.categories.length === 4, '四个品类固定输出');
ok(w.categories[0].category === '电子产品' && w.categories[0].count === 1, '本周电子产品 1');
ok(w.categories[1].category === '学习用品' && w.categories[1].count === 1, '本周学习用品 1');
ok(w.categories[2].category === '生活用品' && w.categories[2].count === 0, '本周生活用品 0');
ok(w.categories[3].category === '其他' && w.categories[3].count === 1, '商品缺失归其他');

// 本月：同样 3 条；上月 1 条 → +200%；按周分 5 桶
const m = statsOf(ALL, LISTINGS, RANGE_MONTH, NOW);
ok(m.total === 3 && m.done === 2, '本月 3 条 / 已完成 2');
ok(m.growth === 200, '本月环比 +200%');
ok(m.trend.labels.length === 5 && m.trend.labels[0] === '第1周' && m.trend.labels[4] === '第5周', '本月按周 5 桶');
ok(m.trend.values.join(',') === '3,0,0,0,0', '本月第 1 周 3 条');

// 本年：5 条全在年内；去年无数据 → 环比为 null（界面显示「—」）；按月 12 桶
const y = statsOf(ALL, LISTINGS, RANGE_YEAR, NOW);
ok(y.total === 5 && y.done === 4, '本年 5 条 / 已完成 4');
ok(y.growth === null, '无上期数据时环比为 null');
ok(y.trend.labels.length === 12 && y.trend.labels[0] === '1月' && y.trend.labels[11] === '12月', '本年 12 个月桶');
ok(y.trend.values[3] === 1 && y.trend.values[10] === 1 && y.trend.values[11] === 3, '4 月 1 条 / 11 月 1 条 / 12 月 3 条');
ok(y.categories[0].count === 2 && y.categories[2].count === 1 && y.categories[3].count === 1, '本年品类分布');

// 空数据与坏数据：不抛异常，全 0
const empty = statsOf([], [], RANGE_WEEK, NOW);
ok(empty.total === 0 && empty.done === 0 && empty.growth === null && empty.carbonKg === 0, '空数据全 0');
ok(empty.trend.values.length === 7 && empty.categories.length === 4, '空数据桶与品类结构不变');
const broken = statsOf([trade('TZ', '乱码', '已完成', 'L1')], LISTINGS, RANGE_WEEK, NOW);
ok(broken.total === 0, '时间无法解析的交易不计入');

// 环比为负：本期少于上期
const down = statsOf([T_C], LISTINGS, RANGE_WEEK, NOW);
ok(down.total === 0 && down.growth === -100, '本期 0 上期 1 → -100%');

// 2 月只有 28 天：没有第 5 周，本月只出 4 个桶
const feb = statsOf([], [], RANGE_MONTH, new Date(2026, 1, 10, 12, 0));
ok(feb.trend.labels.length === 4 && feb.trend.labels[3] === '第4周', '2 月只有 4 个周桶');

console.log('STATS TESTS PASSED · ' + n + ' assertions');
