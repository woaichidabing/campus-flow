import { Trade, TRADE_DONE } from '../model/Trade';
import { Listing } from '../model/Listing';
import { CATEGORIES } from '../data/Categories';

/**
 * 数据统计的纯逻辑 —— 视觉基准第 10 屏。
 * 全部基于本地真实交易数据计算，不含任何写死的示意数字；时间口径集中在这里，页面只负责画。
 */

/** 分段：本周 / 本月 / 本年（顺序对齐参考图） */
export const RANGE_WEEK: string = '本周';
export const RANGE_MONTH: string = '本月';
export const RANGE_YEAR: string = '本年';
export const RANGES: string[] = [RANGE_WEEK, RANGE_MONTH, RANGE_YEAR];

/** 每笔已完成交易估算减少的碳排放（kg）。项目假设值，非权威数据，界面标注「估算」。 */
export const CO2_PER_TRADE_KG: number = 2.4;

export interface TrendData {
  labels: string[];
  values: number[];
}

export interface CategoryStat {
  category: string;
  count: number;
}

export interface StatsSummary {
  /** 范围内交易条数（进行中 + 已完成） */
  total: number;
  /** 范围内已完成条数 */
  done: number;
  /** 环比上期百分比；上期无数据时为 null（界面显示「—」） */
  growth: number | null;
  /** 环保减排估算（kg） */
  carbonKg: number;
  trend: TrendData;
  categories: CategoryStat[];
}

interface Bucket {
  label: string;
  start: Date;
  end: Date;
}

const WEEK_LABELS: string[] = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

function dayStart(d: Date): Date {
  return new Date(d.getFullYear(), d.getMonth(), d.getDate(), 0, 0, 0, 0);
}

function dayEnd(d: Date): Date {
  return new Date(d.getFullYear(), d.getMonth(), d.getDate(), 23, 59, 59, 999);
}

function addDays(d: Date, days: number): Date {
  return new Date(d.getFullYear(), d.getMonth(), d.getDate() + days, d.getHours(), d.getMinutes(), d.getSeconds(), d.getMilliseconds());
}

function inRange(d: Date, start: Date, end: Date): boolean {
  const t = d.getTime();
  return t >= start.getTime() && t <= end.getTime();
}

/**
 * 交易创建时间：取第一步「发布商品」的时间文案（MM-DD HH:mm），按给定年份补全。
 * 格式不符或日期非法（如 02-30）返回 null，该交易不计入统计。
 */
export function tradeDate(trade: Trade, year: number): Date | null {
  if (trade.steps.length === 0) {
    return null;
  }
  const m = /^(\d{2})-(\d{2}) (\d{2}):(\d{2})$/.exec(trade.steps[0].time);
  if (m === null) {
    return null;
  }
  const month = parseInt(m[1], 10);
  const day = parseInt(m[2], 10);
  const hour = parseInt(m[3], 10);
  const minute = parseInt(m[4], 10);
  if (month < 1 || month > 12 || day < 1 || day > 31 || hour > 23 || minute > 59) {
    return null;
  }
  const d = new Date(year, month - 1, day, hour, minute, 0, 0);
  if (Number.isNaN(d.getTime()) || d.getMonth() !== month - 1 || d.getDate() !== day) {
    return null;
  }
  return d;
}

/** 范围起点（含）：本周以周一为第一天。 */
export function rangeStart(range: string, now: Date): Date {
  if (range === RANGE_WEEK) {
    const offset = (now.getDay() + 6) % 7;
    return dayStart(addDays(now, -offset));
  }
  if (range === RANGE_MONTH) {
    return new Date(now.getFullYear(), now.getMonth(), 1, 0, 0, 0, 0);
  }
  return new Date(now.getFullYear(), 0, 1, 0, 0, 0, 0);
}

/** 范围终点（含）：当周周日 / 当月最后一天 / 当年 12-31。 */
export function rangeEnd(range: string, now: Date): Date {
  if (range === RANGE_WEEK) {
    return dayEnd(addDays(rangeStart(range, now), 6));
  }
  if (range === RANGE_MONTH) {
    return new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59, 999);
  }
  return new Date(now.getFullYear(), 11, 31, 23, 59, 59, 999);
}

/** 上一周期：紧邻的等长区间（上周 / 上月 / 去年）。 */
export function prevRange(range: string, now: Date): Bucket {
  if (range === RANGE_WEEK) {
    const start = dayStart(addDays(rangeStart(range, now), -7));
    return { label: '上周', start: start, end: dayEnd(addDays(start, 6)) };
  }
  if (range === RANGE_MONTH) {
    return {
      label: '上月',
      start: new Date(now.getFullYear(), now.getMonth() - 1, 1, 0, 0, 0, 0),
      end: new Date(now.getFullYear(), now.getMonth(), 0, 23, 59, 59, 999)
    };
  }
  return {
    label: '去年',
    start: new Date(now.getFullYear() - 1, 0, 1, 0, 0, 0, 0),
    end: new Date(now.getFullYear() - 1, 11, 31, 23, 59, 59, 999)
  };
}

/** 趋势分桶：本周按天 7 桶，本月按周 5 桶，本年按月 12 桶。 */
function bucketsOf(range: string, now: Date): Bucket[] {
  const out: Bucket[] = [];
  if (range === RANGE_WEEK) {
    const start = rangeStart(range, now);
    for (let i = 0; i < 7; i++) {
      const day = addDays(start, i);
      out.push({ label: WEEK_LABELS[i], start: dayStart(day), end: dayEnd(day) });
    }
    return out;
  }
  if (range === RANGE_MONTH) {
    const year = now.getFullYear();
    const month = now.getMonth();
    const lastDay = new Date(year, month + 1, 0).getDate();
    for (let i = 0; i < 5; i++) {
      const from = i * 7 + 1;
      const to = i === 4 ? lastDay : from + 6;
      if (from > lastDay) {
        break;
      }
      out.push({
        label: '第' + (i + 1).toString() + '周',
        start: new Date(year, month, from, 0, 0, 0, 0),
        end: new Date(year, month, to, 23, 59, 59, 999)
      });
    }
    return out;
  }
  const year = now.getFullYear();
  for (let i = 0; i < 12; i++) {
    out.push({
      label: (i + 1).toString() + '月',
      start: new Date(year, i, 1, 0, 0, 0, 0),
      end: new Date(year, i + 1, 0, 23, 59, 59, 999)
    });
  }
  return out;
}

/** 交易关联商品的品类；商品已删除或品类不在集合内时归「其他」。 */
function categoryOf(listingId: string, listings: Listing[]): string {
  for (let i = 0; i < listings.length; i++) {
    if (listings[i].id === listingId) {
      const c = listings[i].category;
      return CATEGORIES.indexOf(c) >= 0 ? c : '其他';
    }
  }
  return '其他';
}

/**
 * 按分段统计：交易总量、已完成数、环比、减排估算、趋势分桶、品类分布。
 * 时间无法解析的交易直接跳过，不影响其余统计。
 */
export function statsOf(trades: Trade[], listings: Listing[], range: string, now: Date): StatsSummary {
  const year = now.getFullYear();
  const start = rangeStart(range, now);
  const end = rangeEnd(range, now);
  const prev = prevRange(range, now);
  const buckets = bucketsOf(range, now);
  const values: number[] = [];
  for (let i = 0; i < buckets.length; i++) {
    values.push(0);
  }
  const counts: Map<string, number> = new Map();
  let total = 0;
  let done = 0;
  let prevTotal = 0;

  for (let i = 0; i < trades.length; i++) {
    const t = trades[i];
    const d = tradeDate(t, year);
    if (d === null) {
      continue;
    }
    if (inRange(d, prev.start, prev.end)) {
      prevTotal++;
    }
    if (!inRange(d, start, end)) {
      continue;
    }
    total++;
    if (t.status === TRADE_DONE) {
      done++;
    }
    for (let b = 0; b < buckets.length; b++) {
      if (inRange(d, buckets[b].start, buckets[b].end)) {
        values[b] = values[b] + 1;
        break;
      }
    }
    const cat = categoryOf(t.listingId, listings);
    counts.set(cat, (counts.get(cat) ?? 0) + 1);
  }

  const labels: string[] = [];
  for (let i = 0; i < buckets.length; i++) {
    labels.push(buckets[i].label);
  }
  const categories: CategoryStat[] = [];
  for (let i = 0; i < CATEGORIES.length; i++) {
    const item: CategoryStat = { category: CATEGORIES[i], count: counts.get(CATEGORIES[i]) ?? 0 };
    categories.push(item);
  }
  const trend: TrendData = { labels: labels, values: values };
  const growth: number | null = prevTotal === 0 ? null : Math.round((total - prevTotal) / prevTotal * 100);
  const carbonKg: number = Math.round(done * CO2_PER_TRADE_KG * 10) / 10;
  const summary: StatsSummary = {
    total: total,
    done: done,
    growth: growth,
    carbonKg: carbonKg,
    trend: trend,
    categories: categories
  };
  return summary;
}
