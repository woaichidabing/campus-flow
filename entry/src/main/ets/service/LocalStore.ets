import { Listing } from '../model/Listing';
import { Demand } from '../model/Demand';
import { Trade } from '../model/Trade';
import { Message } from '../model/Message';

/**
 * 存储后端接缝：应用用 Preferences 实现，测试用内存实现。
 * LocalStore 只依赖此接口，保持纯逻辑、可独立测试（08 文档要求）。
 */
export interface StoreBackend {
  read(key: string): string | null;
  write(key: string, value: string): void;
  /** 可选：按需把某个键从持久化读进内存（账号作用域键在登录后才出现）。 */
  preload?(key: string): Promise<void>;
}

export class MemoryBackend implements StoreBackend {
  private data: Map<string, string> = new Map();

  read(key: string): string | null {
    const v = this.data.get(key);
    return v === undefined ? null : v;
  }

  write(key: string, value: string): void {
    this.data.set(key, value);
  }
}

const KEY_LISTINGS = 'listings';
const KEY_FAVORITES = 'favorites';
const KEY_DEMANDS = 'demands';
const KEY_TRADES = 'trades';
const KEY_MESSAGES = 'messages';
const KEY_CAMPUS = 'campus';
const KEY_MEETUP_SPOT = 'meetupSpot';

export class LocalStore {
  private backend: StoreBackend;
  private listings: Listing[] = [];
  private favorites: string[] = [];
  private demands: Demand[] = [];
  private trades: Trade[] = [];
  private messages: Message[] = [];

  constructor(backend: StoreBackend) {
    this.backend = backend;
    this.listings = this.loadList(KEY_LISTINGS);
    const rawFav = this.backend.read(KEY_FAVORITES);
    this.favorites = this.parseArray<string>(rawFav);
    this.demands = this.parseArray<Demand>(this.backend.read(KEY_DEMANDS));
    this.trades = this.parseArray<Trade>(this.backend.read(KEY_TRADES));
    this.messages = this.parseArray<Message>(this.backend.read(KEY_MESSAGES));
  }

  /** 容错解析：本地数据损坏时回退空数组，避免启动崩溃。 */
  private parseArray<T>(raw: string | null): T[] {
    if (raw === null || raw.length === 0) {
      return [];
    }
    try {
      const v = JSON.parse(raw) as T[];
      return Array.isArray(v) ? v : [];
    } catch (e) {
      return [];
    }
  }

  private loadList(key: string): Listing[] {
    return this.parseArray<Listing>(this.backend.read(key));
  }

  private saveListings(): void {
    this.backend.write(KEY_LISTINGS, JSON.stringify(this.listings));
  }

  addListing(item: Listing): void {
    this.listings.push(item);
    this.saveListings();
  }

  /** 批量写入：只落盘一次，避免逐条写入时进程被杀把中间态留在本地。 */
  addListings(items: Listing[]): void {
    for (const item of items) {
      this.listings.push(item);
    }
    this.saveListings();
  }

  listListings(): Listing[] {
    return this.listings.slice();
  }

  /** 整体替换商品缓存（云端同步后覆盖本地视图），只落盘一次。 */
  replaceListings(items: Listing[]): void {
    this.listings = items.slice();
    this.saveListings();
  }

  /** 整体替换收藏 id（云端同步后覆盖），保持收藏先后顺序。 */
  replaceFavorites(ids: string[]): void {
    this.favorites = ids.slice();
    this.backend.write(KEY_FAVORITES, JSON.stringify(this.favorites));
  }

  /** 整体替换求购缓存。 */
  replaceDemands(items: Demand[]): void {
    this.demands = items.slice();
    this.backend.write(KEY_DEMANDS, JSON.stringify(this.demands));
  }

  /** 整体替换交易缓存。 */
  replaceTrades(items: Trade[]): void {
    this.trades = items.slice();
    this.backend.write(KEY_TRADES, JSON.stringify(this.trades));
  }

  /** 整体替换消息缓存。 */
  replaceMessages(items: Message[]): void {
    this.messages = items.slice();
    this.backend.write(KEY_MESSAGES, JSON.stringify(this.messages));
  }

  getListing(id: string): Listing | null {
    for (const item of this.listings) {
      if (item.id === id) {
        return item;
      }
    }
    return null;
  }

  isFavorite(id: string): boolean {
    return this.favorites.includes(id);
  }

  /** 收藏 id 列表（按收藏先后），供收藏页排序。 */
  listFavoriteIds(): string[] {
    return this.favorites.slice();
  }

  toggleFavorite(id: string): void {
    const idx = this.favorites.indexOf(id);
    if (idx >= 0) {
      this.favorites.splice(idx, 1);
    } else {
      this.favorites.push(id);
    }
    this.backend.write(KEY_FAVORITES, JSON.stringify(this.favorites));
  }

  addDemand(demand: Demand): void {
    this.demands.push(demand);
    this.backend.write(KEY_DEMANDS, JSON.stringify(this.demands));
  }

  listDemands(): Demand[] {
    return this.demands.slice();
  }

  /** 最近一条求购需求：匹配页默认入口；无需求返回 null。 */
  lastDemand(): Demand | null {
    if (this.demands.length === 0) {
      return null;
    }
    return this.demands[this.demands.length - 1];
  }

  addTrade(trade: Trade): void {
    this.trades.push(trade);
    this.backend.write(KEY_TRADES, JSON.stringify(this.trades));
  }

  listTrades(): Trade[] {
    return this.trades.slice();
  }

  /** 按 id 替换交易（预约/完成时用）；id 不存在返回 false 且不写入。 */
  updateTrade(trade: Trade): boolean {
    for (let i = 0; i < this.trades.length; i++) {
      if (this.trades[i].id === trade.id) {
        this.trades[i] = trade;
        this.backend.write(KEY_TRADES, JSON.stringify(this.trades));
        return true;
      }
    }
    return false;
  }

  /** 读取字符串键；未设置返回空串。 */
  private readText(key: string): string {
    const raw = this.backend.read(key);
    return raw === null ? '' : raw;
  }

  private writeText(key: string, value: string): void {
    this.backend.write(key, value);
  }

  /** 当前账号作用域：校区与常用地点按账号私有，未登录为空作用域。 */
  private scope: string = '';

  setScope(uid: string): void {
    this.scope = uid;
  }

  private scopedKey(key: string): string {
    return this.scope.length > 0 ? key + '_' + this.scope : key;
  }

  /** 当前校区；未设置返回空串，由调用方回落到默认校区。 */
  getCampus(): string {
    return this.readText(this.scopedKey(KEY_CAMPUS));
  }

  setCampus(name: string): void {
    this.writeText(this.scopedKey(KEY_CAMPUS), name);
  }

  /** 常用面交地点；未选过返回空串。 */
  getMeetupSpot(): string {
    return this.readText(this.scopedKey(KEY_MEETUP_SPOT));
  }

  setMeetupSpot(name: string): void {
    this.writeText(this.scopedKey(KEY_MEETUP_SPOT), name);
  }

  addMessage(message: Message): void {
    this.messages.push(message);
    this.backend.write(KEY_MESSAGES, JSON.stringify(this.messages));
  }

  listMessages(): Message[] {
    return this.messages.slice();
  }

  /** 全部标记已读并落库（消息页「全部已读」）。 */
  markAllMessagesRead(): void {
    for (let i = 0; i < this.messages.length; i++) {
      this.messages[i].read = true;
    }
    this.backend.write(KEY_MESSAGES, JSON.stringify(this.messages));
  }

  /** 单条已读并落库；id 不存在返回 false 且不写入。 */
  markMessageRead(id: string): boolean {
    for (let i = 0; i < this.messages.length; i++) {
      if (this.messages[i].id === id) {
        this.messages[i].read = true;
        this.backend.write(KEY_MESSAGES, JSON.stringify(this.messages));
        return true;
      }
    }
    return false;
  }

  /** 清除本地数据：清空全部键并落库，重启后仍为空（设置页「清除本地数据」）。 */
  clearAll(): void {
    this.listings = [];
    this.favorites = [];
    this.demands = [];
    this.trades = [];
    this.messages = [];
    this.saveListings();
    this.backend.write(KEY_FAVORITES, JSON.stringify(this.favorites));
    this.backend.write(KEY_DEMANDS, JSON.stringify(this.demands));
    this.backend.write(KEY_TRADES, JSON.stringify(this.trades));
    this.backend.write(KEY_MESSAGES, JSON.stringify(this.messages));
    this.writeText(this.scopedKey(KEY_CAMPUS), '');
    this.writeText(this.scopedKey(KEY_MEETUP_SPOT), '');
  }
}
