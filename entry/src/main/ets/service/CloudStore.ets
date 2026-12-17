import { Api, ApiResult } from './Api';
import { AppStore } from './AppStore';
import {
  RawRow,
  objList,
  strList,
  toListing,
  toTrade,
  toDemand,
  toMessage,
  toAccount,
  LoginInput,
  RegisterInput,
  ListingInput,
  DemandInput,
  ListingIdInput,
  TradeBookInput,
  TradeIdInput,
  MessageIdInput,
  UploadImageInput
} from './CloudFlow';
import { Listing } from '../model/Listing';
import { Demand } from '../model/Demand';
import { Trade } from '../model/Trade';
import { Message } from '../model/Message';

function text(raw: RawRow, key: string): string {
  const v = raw[key];
  return typeof v === 'string' ? (v as string) : '';
}

function rowOf(raw: RawRow | null, key: string): RawRow | null {
  if (raw === null) {
    return null;
  }
  const v = raw[key];
  if (v === null || v === undefined || typeof v !== 'object') {
    return null;
  }
  return v as RawRow;
}

/** 无入参接口的空请求体。 */
function emptyBody(): Object {
  return new Object();
}

/** 图片上传结果：成功时 error 为空串、url 为云端公网地址；失败时相反。 */
export interface UploadOutcome {
  url: string;
  error: string;
}

/**
 * 云端数据层：所有读写都走云函数，本地 LocalStore 只做缓存。
 *
 * 约定：
 * - 每个方法返回错误文案（空串 = 成功），页面直接 Toast，不用判断布尔；
 * - 写操作成功后统一重新拉取，缓存永远等于云端，避免本地拼装出脏数据；
 * - 断网（offline）时置离线标记，页面顶部提示并禁止写操作，缓存照常可读。
 */
export class CloudStore {
  private static async call(action: string, data: Object): Promise<ApiResult> {
    const result = await Api.post(action, data, AppStore.session().token());
    AppStore.setOffline(result.offline);
    return result;
  }

  /** 公开数据（商品 + 求购）：未登录也能浏览。 */
  static async syncPublic(): Promise<string> {
    const listings = await CloudStore.call('listings.list', emptyBody());
    if (!listings.ok) {
      return listings.error;
    }
    const items: Listing[] = [];
    if (listings.data !== null) {
      for (const row of objList(listings.data, 'items')) {
        items.push(toListing(row));
      }
    }
    AppStore.get().replaceListings(items);
    AppStore.bump();

    const demands = await CloudStore.call('demands.list', emptyBody());
    if (!demands.ok) {
      return demands.error;
    }
    const demandItems: Demand[] = [];
    if (demands.data !== null) {
      for (const row of objList(demands.data, 'items')) {
        demandItems.push(toDemand(row));
      }
    }
    AppStore.get().replaceDemands(demandItems);
    AppStore.bump();
    return '';
  }

  /** 私有数据（收藏 + 交易 + 消息）：未登录时清空缓存。 */
  static async syncPrivate(): Promise<string> {
    const store = AppStore.get();
    if (!AppStore.session().isLoggedIn()) {
      store.replaceFavorites([]);
      store.replaceTrades([]);
      store.replaceMessages([]);
      AppStore.bumpFav();
      AppStore.bumpTrade();
      AppStore.bumpMsg();
      return '';
    }

    const favorites = await CloudStore.call('favorites.list', emptyBody());
    if (!favorites.ok) {
      return favorites.error;
    }
    store.replaceFavorites(favorites.data === null ? [] : strList(favorites.data, 'listingIds'));
    AppStore.bumpFav();

    const trades = await CloudStore.call('trades.list', emptyBody());
    if (!trades.ok) {
      return trades.error;
    }
    const tradeItems: Trade[] = [];
    if (trades.data !== null) {
      for (const row of objList(trades.data, 'items')) {
        tradeItems.push(toTrade(row));
      }
    }
    store.replaceTrades(tradeItems);
    AppStore.bumpTrade();

    const messages = await CloudStore.call('messages.list', emptyBody());
    if (!messages.ok) {
      return messages.error;
    }
    const messageItems: Message[] = [];
    if (messages.data !== null) {
      for (const row of objList(messages.data, 'items')) {
        messageItems.push(toMessage(row));
      }
    }
    store.replaceMessages(messageItems);
    AppStore.bumpMsg();
    return '';
  }

  /** 全量同步：启动、登录、回到前台时调用。 */
  static async syncAll(): Promise<string> {
    const pub = await CloudStore.syncPublic();
    const priv = await CloudStore.syncPrivate();
    return pub.length > 0 ? pub : priv;
  }

  // ---------------------------------------------------------------- 账号

  static async login(phone: string, password: string): Promise<string> {
    const payload: LoginInput = { phone: phone, password: password };
    const result = await CloudStore.call('auth.login', payload);
    if (!result.ok) {
      return result.error;
    }
    const token = result.data === null ? '' : text(result.data, 'token');
    const account = rowOf(result.data, 'account');
    if (token.length === 0 || account === null) {
      return '登录失败，请稍后重试';
    }
    AppStore.session().save(token, toAccount(account));
    AppStore.refreshAuthState();
    await CloudStore.syncAll();
    return '';
  }

  static async register(phone: string, name: string, password: string): Promise<string> {
    const payload: RegisterInput = { phone: phone, name: name, password: password };
    const result = await CloudStore.call('auth.register', payload);
    if (!result.ok) {
      return result.error;
    }
    const token = result.data === null ? '' : text(result.data, 'token');
    const account = rowOf(result.data, 'account');
    if (token.length === 0 || account === null) {
      return '注册失败，请稍后重试';
    }
    AppStore.session().save(token, toAccount(account));
    AppStore.refreshAuthState();
    await CloudStore.syncAll();
    return '';
  }

  /** 退出登录：云端会话尽力删除，本地登录态与私有缓存一定清空。 */
  static async logout(): Promise<string> {
    await CloudStore.call('auth.logout', emptyBody());
    AppStore.session().clear();
    AppStore.refreshAuthState();
    const store = AppStore.get();
    store.replaceFavorites([]);
    store.replaceTrades([]);
    store.replaceMessages([]);
    AppStore.bumpFav();
    AppStore.bumpTrade();
    AppStore.bumpMsg();
    return '';
  }

  /** 注销账号：云端删除账号及其全部数据，本地清空登录态与缓存。 */
  static async deleteAccount(): Promise<string> {
    const result = await CloudStore.call('auth.delete', emptyBody());
    if (!result.ok) {
      return result.error;
    }
    AppStore.session().clear();
    AppStore.refreshAuthState();
    AppStore.clearCache();
    await CloudStore.syncPublic();
    return '';
  }

  /** 清除当前账号数据：云端删除该账号产生的业务数据（账号保留），本地缓存同步刷新。 */
  static async clearAccountData(): Promise<string> {
    const result = await CloudStore.call('auth.clearData', emptyBody());
    if (!result.ok) {
      return result.error;
    }
    AppStore.clearCache();
    return await CloudStore.syncAll();
  }

  // ---------------------------------------------------------------- 写操作

  /** 上传图片（base64 → 云存储），返回公网地址；只上传不落业务表，发布商品时再把地址写进 images。 */
  static async uploadImage(base64: string, ext: string): Promise<UploadOutcome> {
    const payload: UploadImageInput = { base64: base64, ext: ext };
    const result = await CloudStore.call('upload.image', payload);
    if (!result.ok) {
      return { url: '', error: result.error };
    }
    const url = result.data === null ? '' : text(result.data, 'fileId');
    if (url.length === 0) {
      return { url: '', error: '图片上传失败，请稍后重试' };
    }
    return { url: url, error: '' };
  }

  static async publishListing(input: ListingInput): Promise<string> {
    const result = await CloudStore.call('listings.publish', input);
    if (!result.ok) {
      return result.error;
    }
    return await CloudStore.syncPublic();
  }

  static async publishDemand(input: DemandInput): Promise<string> {
    const result = await CloudStore.call('demands.publish', input);
    if (!result.ok) {
      return result.error;
    }
    return await CloudStore.syncPublic();
  }

  static async toggleFavorite(listingId: string): Promise<string> {
    const payload: ListingIdInput = { listingId: listingId };
    const result = await CloudStore.call('favorites.toggle', payload);
    if (!result.ok) {
      return result.error;
    }
    AppStore.get().replaceFavorites(result.data === null ? [] : strList(result.data, 'listingIds'));
    AppStore.bumpFav();
    return '';
  }

  static async createTrade(listingId: string): Promise<string> {
    const payload: ListingIdInput = { listingId: listingId };
    const result = await CloudStore.call('trades.create', payload);
    if (!result.ok) {
      return result.error;
    }
    return await CloudStore.syncPrivate();
  }

  static async bookTrade(tradeId: string, appointment: string): Promise<string> {
    const payload: TradeBookInput = { tradeId: tradeId, appointment: appointment };
    const result = await CloudStore.call('trades.book', payload);
    if (!result.ok) {
      return result.error;
    }
    return await CloudStore.syncPrivate();
  }

  static async completeTrade(tradeId: string): Promise<string> {
    const payload: TradeIdInput = { tradeId: tradeId };
    const result = await CloudStore.call('trades.complete', payload);
    if (!result.ok) {
      return result.error;
    }
    return await CloudStore.syncPrivate();
  }

  static async markMessageRead(id: string): Promise<string> {
    const payload: MessageIdInput = { id: id };
    const result = await CloudStore.call('messages.read', payload);
    if (!result.ok) {
      return result.error;
    }
    return await CloudStore.syncPrivate();
  }

  static async markAllMessagesRead(): Promise<string> {
    const result = await CloudStore.call('messages.readAll', emptyBody());
    if (!result.ok) {
      return result.error;
    }
    return await CloudStore.syncPrivate();
  }
}
