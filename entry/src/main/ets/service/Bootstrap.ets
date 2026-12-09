import { LocalStore } from './LocalStore';
import { Listing } from '../model/Listing';
import { Trade, TRADE_DONE } from '../model/Trade';
import { MSG_CREATED, MSG_DONE } from '../model/Message';
import { buildMessage } from './MessageFlow';

/**
 * 启动播种纯函数：把「种子注入 + 图片重绑 + 历史消息补发」从 AppStore 抽出来，
 * 供启动初始化与设置页「清除本地数据」共用；种子由调用方注入，便于宿主单测。
 */
export interface SeedBundle {
  listings: Listing[];
  trades: Trade[];
  /** 按商品 id 重绑图片：资源 id 跨构建失效，持久化里的 images 不可信；非种子商品返回空数组 */
  imagesOf: (id: string) => ResourceStr[];
}

/** 交易时间线里最后一个带时间的节点文案，作为消息时间。 */
export function lastStepTime(trade: Trade): string {
  let out: string = '';
  for (const s of trade.steps) {
    if (s.time.length > 0) {
      out = s.time;
    }
  }
  return out;
}

/**
 * 保证存储里有数据：商品/交易为空时注入种子，图片一律按 id 重绑，
 * 消息为空时按现有交易补发已读历史消息（不产生未读角标）。已存在的数据不覆盖，可重复执行。
 */
export function ensureSeeded(store: LocalStore, seed: SeedBundle): void {
  if (store.listListings().length === 0) {
    for (const s of seed.listings) {
      store.addListing(s);
    }
  }
  for (const it of store.listListings()) {
    // 仅种子商品重绑打包图；用户发布的商品保留自己的本地图片 URI
    const imgs = seed.imagesOf(it.id);
    if (imgs.length > 0) {
      it.images = imgs;
    }
  }
  if (store.listTrades().length === 0) {
    for (const t of seed.trades) {
      store.addTrade(t);
    }
  }
  if (store.listMessages().length === 0) {
    for (const t of store.listTrades()) {
      const m = buildMessage(t.status === TRADE_DONE ? MSG_DONE : MSG_CREATED, t, 'M' + t.id, lastStepTime(t), '');
      if (m !== null) {
        m.read = true;
        store.addMessage(m);
      }
    }
  }
}
