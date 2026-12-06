import { preferences } from '@kit.ArkData';
import { LocalStore, StoreBackend } from './LocalStore';
import { SEED_LISTINGS, SEED_TRADES, seedImagesOf } from '../data/SeedData';
import { Trade, TRADE_DONE } from '../model/Trade';
import { MSG_CREATED, MSG_DONE } from '../model/Message';
import { buildMessage } from './MessageFlow';

/** Preferences 后端：内存缓存同步读写 + 异步落盘，保持 LocalStore 纯同步可测。 */
class PreferencesBackend implements StoreBackend {
  private pref: preferences.Preferences | null = null;
  private cache: Map<string, string> = new Map();

  async init(context: Context): Promise<void> {
    this.pref = await preferences.getPreferences(context, 'campus_flow');
    const keys: string[] = ['listings', 'favorites', 'demands', 'trades', 'messages', 'campus', 'meetupSpot'];
    for (const k of keys) {
      const v = await this.pref.get(k, '');
      if (typeof v === 'string' && v.length > 0) {
        this.cache.set(k, v);
      }
    }
  }

  read(key: string): string | null {
    const v = this.cache.get(key);
    return v === undefined ? null : v;
  }

  write(key: string, value: string): void {
    this.cache.set(key, value);
    if (this.pref !== null) {
      this.pref.put(key, value).then(() => {
        return this.pref?.flush();
      }).catch(() => {
        // 落盘失败保留内存缓存，下次写入重试
      });
    }
  }
}

/** 应用级存储单例：启动时初始化并注入种子数据。 */
export class AppStore {
  private static instance: LocalStore | null = null;

  static async init(context: Context): Promise<void> {
    const backend = new PreferencesBackend();
    await backend.init(context);
    const store = new LocalStore(backend);
    if (store.listListings().length === 0) {
      for (const s of SEED_LISTINGS) {
        store.addListing(s);
      }
    }
    // 资源 id 跨构建失效：启动时按 id 重绑图片，忽略持久化里的 images
    for (const it of store.listListings()) {
      it.images = seedImagesOf(it.id);
    }
    // 交易种子：仅首次（trades 键为空）注入，之后以持久化数据为准
    if (store.listTrades().length === 0) {
      for (const t of SEED_TRADES) {
        store.addTrade(t);
      }
    }
    // 历史消息补发：仅首次（messages 键为空）按现有交易生成，一律已读，不产生未读角标
    if (store.listMessages().length === 0) {
      for (const t of store.listTrades()) {
        const m = buildMessage(t.status === TRADE_DONE ? MSG_DONE : MSG_CREATED, t, 'M' + t.id, AppStore.lastStepTime(t), '');
        if (m !== null) {
          m.read = true;
          store.addMessage(m);
        }
      }
    }
    AppStore.instance = store;
  }

  /** 交易时间线里最后一个带时间的节点文案，作为消息时间。 */
  private static lastStepTime(trade: Trade): string {
    let out: string = '';
    for (const s of trade.steps) {
      if (s.time.length > 0) {
        out = s.time;
      }
    }
    return out;
  }

  static get(): LocalStore {
    if (AppStore.instance === null) {
      throw new Error('AppStore 尚未初始化');
    }
    return AppStore.instance;
  }

  /** 数据变更后通知首页刷新 */
  static bump(): void {
    const cur = AppStorage.get<number>('dataVersion') ?? 0;
    AppStorage.setOrCreate('dataVersion', cur + 1);
  }

  /** 收藏变更后通知收藏页刷新（收藏页用 @StorageProp('favVersion') 监听）。 */
  static bumpFav(): void {
    const cur = AppStorage.get<number>('favVersion') ?? 0;
    AppStorage.setOrCreate('favVersion', cur + 1);
  }

  /** 交易新增或状态变更后通知交易页/个人中心刷新。 */
  static bumpTrade(): void {
    const cur = AppStorage.get<number>('tradeVersion') ?? 0;
    AppStorage.setOrCreate('tradeVersion', cur + 1);
  }

  /** 切换校区后通知首页定位行刷新。 */
  static bumpCampus(): void {
    const cur = AppStorage.get<number>('campusVersion') ?? 0;
    AppStorage.setOrCreate('campusVersion', cur + 1);
  }

  /** 消息新增或已读状态变更后通知消息页与底部角标刷新。 */
  static bumpMsg(): void {
    const cur = AppStorage.get<number>('msgVersion') ?? 0;
    AppStorage.setOrCreate('msgVersion', cur + 1);
  }

  /** 新消息 id：时间戳 + 进程内序号，避免同一毫秒内两条消息撞 id（列表 key 依赖 id 唯一）。 */
  private static msgSeq: number = 0;

  static nextMessageId(): string {
    AppStore.msgSeq++;
    return 'M' + Date.now().toString() + '_' + AppStore.msgSeq.toString();
  }
}
