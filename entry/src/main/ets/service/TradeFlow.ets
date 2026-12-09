import { Listing } from '../model/Listing';
import { Trade, TradeStep, TRADE_ONGOING, TRADE_DONE, STEP_DONE, STEP_CURRENT, STEP_TODO } from '../model/Trade';

/**
 * 交易流程纯函数：发起 / 预约 / 完成，全部返回新对象、不改入参，便于宿主单测。
 * 时间线固定四步（发布商品 → 买家已联系 → 交易进行中 → 交易完成），与参考图第 7 屏一致。
 */

/** 当前态节点的默认副文案。 */
export const MEETUP_NOTE: string = '请按约定时间面交';
/** 预约文案前缀。 */
export const BOOK_PREFIX: string = '已预约面交：';

function pad2(v: number): string {
  return v < 10 ? '0' + v.toString() : v.toString();
}

/** 时间文案「MM-DD HH:mm」，对齐参考图「04-15 10:20」。 */
export function formatTradeTime(d: Date): string {
  return pad2(d.getMonth() + 1) + '-' + pad2(d.getDate()) + ' ' + pad2(d.getHours()) + ':' + pad2(d.getMinutes());
}

/** 由商品生成一条进行中的交易：前两步已达成，第三步当前态，第四步未达成。 */
export function createTrade(listing: Listing, id: string, nowText: string): Trade {
  const steps: TradeStep[] = [
    { label: '发布商品', time: nowText, note: '', state: STEP_DONE },
    { label: '买家已联系', time: nowText, note: '', state: STEP_DONE },
    { label: '交易进行中', time: '', note: MEETUP_NOTE, state: STEP_CURRENT },
    { label: '交易完成', time: '', note: '', state: STEP_TODO }
  ];
  return {
    id: id,
    listingId: listing.id,
    title: listing.title,
    price: listing.price,
    status: TRADE_ONGOING,
    steps: steps
  };
}

function currentIndex(trade: Trade): number {
  for (let i = 0; i < trade.steps.length; i++) {
    if (trade.steps[i].state === STEP_CURRENT) {
      return i;
    }
  }
  return -1;
}

function copySteps(steps: TradeStep[]): TradeStep[] {
  const out: TradeStep[] = [];
  for (let i = 0; i < steps.length; i++) {
    const s = steps[i];
    out.push({ label: s.label, time: s.time, note: s.note, state: s.state });
  }
  return out;
}

function withSteps(trade: Trade, steps: TradeStep[], status: string): Trade {
  return {
    id: trade.id,
    listingId: trade.listingId,
    title: trade.title,
    price: trade.price,
    status: status,
    steps: steps
  };
}

/** 预约面交：把约定时间写进当前态节点的副文案；空文案忽略。 */
export function bookTrade(trade: Trade, appointment: string): Trade {
  const idx = currentIndex(trade);
  if (idx < 0 || appointment.length === 0) {
    return trade;
  }
  const steps = copySteps(trade.steps);
  steps[idx].note = BOOK_PREFIX + appointment;
  return withSteps(trade, steps, trade.status);
}

/** 确认交易完成：当前态与未达成节点全部转已达成并打时间，状态转已完成；已完成交易保持不变。 */
export function completeTrade(trade: Trade, nowText: string): Trade {
  if (trade.status === TRADE_DONE) {
    return trade;
  }
  const steps = copySteps(trade.steps);
  for (let i = 0; i < steps.length; i++) {
    if (steps[i].state === STEP_CURRENT) {
      steps[i].state = STEP_DONE;
      steps[i].time = nowText;
      steps[i].note = '';
    } else if (steps[i].state === STEP_TODO) {
      steps[i].state = STEP_DONE;
      steps[i].time = nowText;
    }
  }
  return withSteps(trade, steps, TRADE_DONE);
}

/** 同一商品是否已有指定状态的交易（进行中/已完成判断共用）。 */
function hasTradeWithStatus(trades: Trade[], listingId: string, status: string): boolean {
  for (let i = 0; i < trades.length; i++) {
    if (trades[i].listingId === listingId && trades[i].status === status) {
      return true;
    }
  }
  return false;
}

/** 同一商品已有进行中交易时不再重复发起。 */
export function hasOngoingTrade(trades: Trade[], listingId: string): boolean {
  return hasTradeWithStatus(trades, listingId, TRADE_ONGOING);
}

/** 同一商品已有已完成交易时不可再发起（避免一件商品被重复卖出）。 */
export function hasFinishedTrade(trades: Trade[], listingId: string): boolean {
  return hasTradeWithStatus(trades, listingId, TRADE_DONE);
}

/** 列表展示顺序：存储按时间正序追加，这里倒序让最新发起的排最前；返回新数组不改入参。 */
export function newestFirst(trades: Trade[]): Trade[] {
  const out: Trade[] = [];
  for (let i = trades.length - 1; i >= 0; i--) {
    out.push(trades[i]);
  }
  return out;
}
