import { preferences } from '@kit.ArkData';
import { LocalStore, StoreBackend } from './LocalStore';
import { Session } from './Session';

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
    const keys: string[] = [
      'listings', 'favorites', 'demands', 'trades', 'messages', 'campus', 'meetupSpot',
      'session_token', 'session_account'
    ];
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

  /** 账号作用域键（campus_<uid> 等）在登录后才出现，按需从 Preferences 读进内存。 */
  async preload(key: string): Promise<void> {
    const pref = this.pref;
    if (pref === null || this.cache.has(key)) {
      return;
    }
    const v = await pref.get(key, '');
    if (typeof v === 'string' && v.length > 0) {
      this.cache.set(key, v);
    }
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

/**
 * 应用级单例：本地缓存（LocalStore）+ 登录态（Session）+ 跨页面变更通知。
 *
 * 数据源已上云：本地只做缓存，断网时页面读缓存、禁止写操作；
 * 不再播种本地种子，避免未登录浏览时看到与云端不一致的假数据。
 */
export class AppStore {
  private static instance: LocalStore | null = null;
  private static sessionInstance: Session | null = null;
  private static backend: PreferencesBackend | null = null;

  static async init(context: Context): Promise<void> {
    const backend = new PreferencesBackend();
    await backend.init(context);
    AppStore.backend = backend;
    AppStore.instance = new LocalStore(backend);
    AppStore.sessionInstance = new Session(backend);
    AppStore.refreshAuthState();
  }

  static get(): LocalStore {
    if (AppStore.instance === null) {
      throw new Error('AppStore 尚未初始化');
    }
    return AppStore.instance;
  }

  static session(): Session {
    if (AppStore.sessionInstance === null) {
      throw new Error('Session 尚未初始化');
    }
    return AppStore.sessionInstance;
  }

  /** 把登录态同步到 AppStorage，供各页面 @StorageProp 响应式读取。 */
  static refreshAuthState(): void {
    const session = AppStore.session();
    const account = session.account();
    const uid = account === null ? '' : account.uid;
    // 校区与常用地点按账号私有：切换作用域并把该账号的偏好读进内存
    AppStore.get().setScope(uid);
    const backend = AppStore.backend;
    if (backend !== null && uid.length > 0) {
      backend.preload('campus_' + uid);
      backend.preload('meetupSpot_' + uid);
    }
    AppStorage.setOrCreate('isLoggedIn', session.isLoggedIn());
    AppStorage.setOrCreate('currentUserName', account === null ? '' : account.name);
    AppStorage.setOrCreate('currentUserId', account === null ? '' : account.uid);
    AppStorage.setOrCreate('currentUserPhone', account === null ? '' : account.phone);
    AppStore.bumpAuth();
  }

  /** 清空本地缓存（不恢复种子）：用于登出、注销与清除当前账号数据。 */
  static clearCache(): void {
    const store = AppStore.get();
    store.replaceListings([]);
    store.replaceFavorites([]);
    store.replaceDemands([]);
    store.replaceTrades([]);
    store.replaceMessages([]);
    AppStore.bump();
    AppStore.bumpFav();
    AppStore.bumpTrade();
    AppStore.bumpMsg();
  }

  /** 离线标记：断网时页面顶部提示并禁止写操作。 */
  static setOffline(offline: boolean): void {
    const cur = AppStorage.get<boolean>('offline') ?? false;
    if (cur !== offline) {
      AppStorage.setOrCreate('offline', offline);
    }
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

  /** 登录态变更后通知个人中心、设置页等刷新。 */
  static bumpAuth(): void {
    const cur = AppStorage.get<number>('authVersion') ?? 0;
    AppStorage.setOrCreate('authVersion', cur + 1);
  }

  /** 新消息 id：时间戳 + 进程内序号，避免同一毫秒内两条消息撞 id（列表 key 依赖 id 唯一）。 */
  private static msgSeq: number = 0;

  static nextMessageId(): string {
    AppStore.msgSeq++;
    return 'M' + Date.now().toString() + '_' + AppStore.msgSeq.toString();
  }
}
