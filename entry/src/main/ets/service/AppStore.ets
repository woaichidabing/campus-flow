import { preferences } from '@kit.ArkData';
import { LocalStore, StoreBackend } from './LocalStore';
import { SEED_LISTINGS, SEED_TRADES, seedImagesOf } from '../data/SeedData';
import { ensureSeeded, SeedBundle } from './Bootstrap';

/** Preferences 后端：内存缓存同步读写 + 异步落盘，保持 LocalStore 纯同步可测。 */
class PreferencesBackend implements StoreBackend {
  private pref: preferences.Preferences | null = null;
  private cache: Map<string, string> = new Map();
  /**
   * 写入串行队列：put + flush 是异步的，并发写入时落盘顺序不保证，
   * 可能把较早的中间态留到最后（清除数据后立刻杀进程就只剩半截种子）。
   * 串行后最终落盘值恒等于最后一次写入。
   */
  private queue: Promise<void> = Promise.resolve();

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
    const pref = this.pref;
    if (pref === null) {
      return;
    }
    this.queue = this.queue.then(() => {
      return pref.put(key, value);
    }).then(() => {
      return pref.flush();
    }).catch(() => {
      // 落盘失败保留内存缓存，下次写入重试
    });
  }
}

/** 应用级存储单例：启动时初始化并注入种子数据。 */
export class AppStore {
  private static instance: LocalStore | null = null;

  /** 注入用种子：真实数据源在 AppStore，播种逻辑在 Bootstrap（纯函数，可单测）。 */
  private static seed(): SeedBundle {
    return { listings: SEED_LISTINGS, trades: SEED_TRADES, imagesOf: seedImagesOf };
  }

  static async init(context: Context): Promise<void> {
    const backend = new PreferencesBackend();
    await backend.init(context);
    const store = new LocalStore(backend);
    ensureSeeded(store, AppStore.seed());
    AppStore.instance = store;
  }

  /** 清除本地数据并恢复初始示例（设置页）：清空全部键后重新播种，再通知各页面刷新。 */
  static resetToSeed(): void {
    const store = AppStore.get();
    store.clearAll();
    ensureSeeded(store, AppStore.seed());
    AppStore.bump();
    AppStore.bumpFav();
    AppStore.bumpTrade();
    AppStore.bumpCampus();
    AppStore.bumpMsg();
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
