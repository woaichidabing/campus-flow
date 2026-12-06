import {
  buildMessage, unreadCount, markAllRead, markRead, messageNewestFirst
} from '../entry/src/main/ets/service/MessageFlow';
import { Message, MSG_CREATED, MSG_BOOKED, MSG_DONE } from '../entry/src/main/ets/model/Message';
import { Trade, TradeStep } from '../entry/src/main/ets/model/Trade';

let n = 0;
function ok(cond: boolean, msg: string): void {
  if (!cond) {
    throw new Error('FAILED: ' + msg);
  }
  n++;
}

const step: TradeStep = { label: '发布商品', time: '12-06 10:00', note: '', state: 'done' };
const trade: Trade = { id: 'T100', listingId: 'L100', title: '联想笔记本', price: 1800, status: '进行中', steps: [step] };

// 发起交易消息：带商品名与价格，默认未读
const m1 = buildMessage(MSG_CREATED, trade, 'M1', '12-06 10:00', '');
ok(m1 !== null, 'created message built');
ok(m1!.kind === MSG_CREATED, 'kind kept');
ok(m1!.tradeId === 'T100', 'tradeId linked');
ok(m1!.title === '交易已发起', 'created title');
ok(m1!.body.indexOf('联想笔记本') >= 0 && m1!.body.indexOf('1800') >= 0, 'created body has goods and price');
ok(m1!.time === '12-06 10:00', 'time is now text');
ok(m1!.read === false, 'new message unread');

// 预约面交消息：正文带预约时间；空预约给兜底文案
const m2 = buildMessage(MSG_BOOKED, trade, 'M2', '12-06 10:05', '12-08 18:00 图书馆门口');
ok(m2 !== null && m2!.title === '已预约面交', 'booked title');
ok(m2!.body.indexOf('12-08 18:00 图书馆门口') >= 0, 'booked body has appointment');
const m2b = buildMessage(MSG_BOOKED, trade, 'M2', '12-06 10:05', '');
ok(m2b !== null && m2b!.body.indexOf('待定') >= 0, 'blank appointment falls back');

// 交易完成消息
const m3 = buildMessage(MSG_DONE, trade, 'M3', '12-06 10:30', '');
ok(m3 !== null && m3!.title === '交易已完成', 'done title');
ok(m3!.body.indexOf('联想笔记本') >= 0, 'done body has goods');

// 未知类型不生成消息
ok(buildMessage('unknown', trade, 'M9', '12-06 10:00', '') === null, 'unknown kind -> null');

// 未读数与全部已读
const list: Message[] = [m1!, m2!, m3!];
ok(unreadCount(list) === 3, 'all unread');
ok(unreadCount([]) === 0, 'empty list unread 0');
const readAll = markAllRead(list);
ok(unreadCount(readAll) === 0, 'markAllRead clears unread');
ok(unreadCount(list) === 3, 'markAllRead does not mutate input');
ok(readAll.length === 3 && readAll[0].id === 'M1', 'markAllRead keeps order and items');

// 列表倒序：最新在前，不改入参
const ordered = messageNewestFirst([m1!, m2!, m3!]);
ok(ordered[0].id === 'M3' && ordered[2].id === 'M1', 'newest first');
ok(list.length === 3 && list[0].id === 'M1', 'newestFirst does not mutate input');

// 单条已读：只改目标条，未知 id 原样返回，均不改入参
const one = markRead(list, 'M2');
ok(one[1].read === true, 'target marked read');
ok(one[0].read === false && one[2].read === false, 'others untouched');
ok(unreadCount(list) === 3, 'markRead does not mutate input');
const none = markRead(list, 'M404');
ok(unreadCount(none) === 3, 'unknown id keeps unread');

console.log('MESSAGEFLOW TESTS PASSED · ' + n + ' assertions');
