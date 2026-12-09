import { createTrade, bookTrade, completeTrade, hasOngoingTrade, hasFinishedTrade, formatTradeTime, newestFirst } from '../entry/src/main/ets/service/TradeFlow';
import { Listing } from '../entry/src/main/ets/model/Listing';
import { Trade } from '../entry/src/main/ets/model/Trade';

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

const listing: Listing = {
  id: 'L900',
  title: '台灯 学习用',
  category: '生活用品',
  price: 89,
  description: '',
  condition: '9成新',
  campus: '北京大学',
  meetupLocation: '图书馆门口',
  sellerId: 'U002',
  images: [],
  createdAt: '刚刚',
  status: '在售'
};

// 时间文案：月-日 时:分，个位数补零（参考图格式「04-15 10:20」）
ok(formatTradeTime(new Date(2026, 11, 5, 9, 5)) === '12-05 09:05', 'month day hour minute padded');
ok(formatTradeTime(new Date(2026, 0, 15, 10, 20)) === '01-15 10:20', 'january not month 0');

// 发起交易：固定四步，前两步已达成、第三步当前态、第四步未达成
const t1 = createTrade(listing, 'T900', '12-05 09:05');
ok(t1.id === 'T900' && t1.listingId === 'L900', 'id and listingId bound');
ok(t1.title === '台灯 学习用' && t1.price === 89, 'title and price from listing');
ok(t1.status === '进行中', 'new trade is ongoing');
ok(t1.steps.length === 4, 'four fixed steps');
ok(t1.steps[0].label === '发布商品' && t1.steps[0].time === '12-05 09:05' && t1.steps[0].state === 'done', 'step1 done with time');
ok(t1.steps[1].label === '买家已联系' && t1.steps[1].state === 'done', 'step2 done');
ok(t1.steps[2].label === '交易进行中' && t1.steps[2].state === 'current' && t1.steps[2].note === '请按约定时间面交', 'step3 current with meetup note');
ok(t1.steps[3].label === '交易完成' && t1.steps[3].state === 'todo', 'step4 todo');

// 预约面交：只改当前节点副文案，返回新对象、不改入参
const t2 = bookTrade(t1, '12-08 18:00 图书馆门口');
ok(t2 !== t1, 'book returns new trade');
ok(t1.steps[2].note === '请按约定时间面交', 'input not mutated');
ok(t2.steps[2].note === '已预约面交：12-08 18:00 图书馆门口', 'note records appointment');
ok(t2.steps[2].state === 'current' && t2.status === '进行中', 'still current and ongoing');
ok(t2.steps[0].time === t1.steps[0].time && t2.steps[3].state === 'todo', 'other steps untouched');
ok(bookTrade(t1, '').steps[2].note === '请按约定时间面交', 'empty appointment ignored');

// 确认交易完成：当前态与未达成节点全部变已达成，状态转已完成
const t3 = completeTrade(t2, '12-08 18:30');
ok(t3.status === '已完成', 'completed status');
ok(t3.steps[2].state === 'done' && t3.steps[2].time === '12-08 18:30', 'current becomes done with time');
ok(t3.steps[2].note === '', 'done step drops meetup note');
ok(t3.steps[3].state === 'done' && t3.steps[3].time === '12-08 18:30', 'todo becomes done');
ok(t2.steps[2].state === 'current' && t2.status === '进行中', 'input not mutated');
ok(completeTrade(t3, '12-09 10:00').steps[3].time === '12-08 18:30', 'completing twice keeps first time');

// 防重复发起：同一商品已有进行中交易时不再新建
ok(hasOngoingTrade([t1], 'L900') === true, 'ongoing same listing blocks');
ok(hasOngoingTrade([t3], 'L900') === false, 'completed does not block');
ok(hasOngoingTrade([t1], 'L001') === false, 'other listing not blocked');
ok(hasOngoingTrade([], 'L900') === false, 'empty safe');

// 交易已完成的商品不可再发起（避免同一商品被重复卖出）
ok(hasFinishedTrade([t3], 'L900') === true, 'completed same listing blocks');
ok(hasFinishedTrade([t1], 'L900') === false, 'ongoing does not count as finished');
ok(hasFinishedTrade([t3], 'L001') === false, 'other listing not affected');
ok(hasFinishedTrade([], 'L900') === false, 'empty safe');
ok(hasFinishedTrade([t1, t3], 'L900') === true, 'mixed list still detects finished');

// 列表顺序：最新发起的排最前（存储按时间正序追加），不改入参
function lite(id: string): Trade {
  return { id: id, listingId: 'L900', title: id, price: 1, status: '进行中', steps: [] };
}
const orderList: Trade[] = [lite('TA'), lite('TB'), lite('TC')];
ok(newestFirst(orderList).map((x: Trade) => x.id).join(',') === 'TC,TB,TA', 'newest first');
ok(newestFirst([]).length === 0, 'empty safe');
ok(orderList.map((x: Trade) => x.id).join(',') === 'TA,TB,TC', 'input order not mutated');

console.log('TRADEFLOW TESTS PASSED · ' + n + ' assertions');
