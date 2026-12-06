import { Message, MSG_CREATED, MSG_BOOKED, MSG_DONE } from '../model/Message';
import { Trade } from '../model/Trade';

/**
 * 交易动态消息纯函数：按事件类型生成消息文案、统计未读、全部已读、列表倒序。
 * 全部返回新对象、不改入参，便于宿主单测。
 */

/** 按事件类型生成一条未读消息；未知类型返回 null（调用方不写入）。 */
export function buildMessage(kind: string, trade: Trade, id: string, nowText: string, appointment: string): Message | null {
  let title: string = '';
  let body: string = '';
  if (kind === MSG_CREATED) {
    title = '交易已发起';
    body = trade.title + ' · ¥' + trade.price.toString() + '，买家已联系你';
  } else if (kind === MSG_BOOKED) {
    title = '已预约面交';
    body = trade.title + ' · 面交时间：' + (appointment.length > 0 ? appointment : '待定');
  } else if (kind === MSG_DONE) {
    title = '交易已完成';
    body = trade.title + ' · ¥' + trade.price.toString() + '，感谢使用校园流转';
  } else {
    return null;
  }
  return {
    id: id,
    tradeId: trade.id,
    kind: kind,
    title: title,
    body: body,
    time: nowText,
    read: false
  };
}

/** 未读条数。 */
export function unreadCount(list: Message[]): number {
  let n = 0;
  for (let i = 0; i < list.length; i++) {
    if (!list[i].read) {
      n++;
    }
  }
  return n;
}

/** 全部标记已读：返回新数组，不改入参。 */
export function markAllRead(list: Message[]): Message[] {
  const out: Message[] = [];
  for (let i = 0; i < list.length; i++) {
    const m = list[i];
    out.push({
      id: m.id,
      tradeId: m.tradeId,
      kind: m.kind,
      title: m.title,
      body: m.body,
      time: m.time,
      read: true
    });
  }
  return out;
}

/** 单条已读：返回新数组，只把目标条改为已读；未知 id 原样返回；不改入参。 */
export function markRead(list: Message[], id: string): Message[] {
  const out: Message[] = [];
  for (let i = 0; i < list.length; i++) {
    const m = list[i];
    out.push({
      id: m.id,
      tradeId: m.tradeId,
      kind: m.kind,
      title: m.title,
      body: m.body,
      time: m.time,
      read: m.read || m.id === id
    });
  }
  return out;
}

/** 列表展示顺序：存储按时间正序追加，这里倒序让最新消息排最前；返回新数组不改入参。 */
export function messageNewestFirst(list: Message[]): Message[] {
  const out: Message[] = [];
  for (let i = list.length - 1; i >= 0; i--) {
    out.push(list[i]);
  }
  return out;
}
