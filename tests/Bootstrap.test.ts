import { ensureSeeded, lastStepTime, SeedBundle } from '../entry/src/main/ets/service/Bootstrap';
import { LocalStore, MemoryBackend, StoreBackend } from '../entry/src/main/ets/service/LocalStore';
import { Listing } from '../entry/src/main/ets/model/Listing';
import { Trade, TradeStep, TRADE_DONE, TRADE_ONGOING, STEP_DONE, STEP_CURRENT, STEP_TODO } from '../entry/src/main/ets/model/Trade';
import { MSG_CREATED, MSG_DONE } from '../entry/src/main/ets/model/Message';

let n = 0;
function ok(cond: boolean, msg: string): void {
  if (!cond) {
    throw new Error('FAILED: ' + msg);
  }
  n++;
}

function makeListing(id: string): Listing {
  return {
    id: id,
    title: '商品' + id,
    category: '电子产品',
    price: 100,
    description: '描述',
    condition: '9成新',
    campus: '北京大学',
    meetupLocation: '图书馆门口',
    sellerId: 'U001',
    images: [],
    createdAt: '12-01 10:00',
    status: '在售'
  };
}

function makeTrade(id: string, status: string, times: string[]): Trade {
  const steps: TradeStep[] = [
    { label: '发布商品', time: times[0], note: '', state: STEP_DONE },
    { label: '买家已联系', time: times[1], note: '', state: STEP_DONE },
    { label: '交易进行中', time: times[2], note: '', state: status === TRADE_DONE ? STEP_DONE : STEP_CURRENT },
    { label: '交易完成', time: times[3], note: '', state: status === TRADE_DONE ? STEP_DONE : STEP_TODO }
  ];
  return { id: id, listingId: 'L1', title: '商品L1', price: 100, status: status, steps: steps };
}

const seed: SeedBundle = {
  listings: [makeListing('L1'), makeListing('L2')],
  trades: [
    makeTrade('T1', TRADE_DONE, ['12-01 10:00', '12-01 10:05', '12-02 09:00', '12-02 09:30']),
    makeTrade('T2', TRADE_ONGOING, ['12-03 10:00', '12-03 10:05', '', ''])
  ],
  // 与真实实现同契约：只有种子商品的 id 才返回图片，非种子商品返回空数组
  imagesOf: (id: string): ResourceStr[] => (id === 'L1' || id === 'L2') ? (['img-' + id] as unknown as ResourceStr[]) : []
};

function newStore(): LocalStore {
  return new LocalStore(new MemoryBackend());
}

// 1. 空存储：注入种子商品与交易，并按现有交易补发已读历史消息
const s1 = newStore();
ensureSeeded(s1, seed);
ok(s1.listListings().length === 2, 'seed listings injected');
ok(s1.listTrades().length === 2, 'seed trades injected');
const msgs1 = s1.listMessages();
ok(msgs1.length === 2, 'history messages backfilled per trade');
ok(msgs1[0].id === 'MT1' && msgs1[0].kind === MSG_DONE, 'done trade -> done message');
ok(msgs1[1].id === 'MT2' && msgs1[1].kind === MSG_CREATED, 'ongoing trade -> created message');
ok(msgs1[0].read === true && msgs1[1].read === true, 'backfilled messages are read');
ok(msgs1[0].time === '12-02 09:30', 'message time is last step time');
ok(msgs1[1].time === '12-03 10:05', 'ongoing message time is last non-empty step time');

// 2. 图片按 id 重绑（资源 id 跨构建失效）
const imgs = s1.listListings()[0].images;
ok(imgs.length === 1 && (imgs[0] as unknown as string) === 'img-L1', 'images rebound by id');

// 3. 幂等：重复执行不重复注入
ensureSeeded(s1, seed);
ok(s1.listListings().length === 2 && s1.listTrades().length === 2 && s1.listMessages().length === 2, 'ensureSeeded is idempotent');

// 4. 用户数据不被覆盖
const s2 = newStore();
const mine = makeListing('L99');
mine.images = ['file:///data/storage/el2/base/files/img_1.jpg'] as unknown as ResourceStr[];
s2.addListing(mine);
s2.addTrade(makeTrade('T99', TRADE_ONGOING, ['12-05 10:00', '12-05 10:01', '', '']));
s2.addMessage({
  id: 'MX',
  tradeId: 'T99',
  kind: MSG_CREATED,
  title: '交易已发起',
  body: '正文',
  time: '12-05 10:01',
  read: false
});
ensureSeeded(s2, seed);
ok(s2.listListings().length === 1 && s2.listListings()[0].id === 'L99', 'existing listings kept');
ok(s2.listTrades().length === 1 && s2.listTrades()[0].id === 'T99', 'existing trades kept');
ok(s2.listMessages().length === 1 && s2.listMessages()[0].id === 'MX', 'existing messages kept');

// 4b. 用户自己发布的商品图片（本地 URI）不被种子的图片重绑清掉
const kept = s2.listListings()[0].images;
ok(kept.length === 1, 'user images not cleared by rebind');
ok((kept[0] as unknown as string) === 'file:///data/storage/el2/base/files/img_1.jpg', 'user image uri preserved');

// 5. 清除后重新播种（设置页「清除本地数据」语义）
const s3 = newStore();
ensureSeeded(s3, seed);
s3.setCampus('清华大学');
s3.setMeetupSpot('紫荆学生公寓');
s3.clearAll();
ok(s3.listListings().length === 0 && s3.listMessages().length === 0, 'clearAll empties store');
ok(s3.getCampus() === '' && s3.getMeetupSpot() === '', 'clearAll resets text keys');
ensureSeeded(s3, seed);
ok(s3.listListings().length === 2 && s3.listTrades().length === 2, 'reseeded after clear');
ok(s3.listMessages().length === 2 && s3.listMessages()[0].read === true, 'backfilled messages read after reset');

// 6. lastStepTime：取最后一个带时间的节点；全空返回空串
ok(lastStepTime(makeTrade('T8', TRADE_ONGOING, ['12-01 10:00', '12-01 10:05', '', ''])) === '12-01 10:05', 'last non-empty step time');
ok(lastStepTime(makeTrade('T9', TRADE_ONGOING, ['', '', '', ''])) === '', 'no time -> empty string');

// 7. 播种只落一次 listings：逐条写入会在「清除数据后立刻杀进程」时把中间态落盘
class CountingBackend implements StoreBackend {
  data: Map<string, string> = new Map();
  writes: Map<string, number> = new Map();

  read(key: string): string | null {
    const v = this.data.get(key);
    return v === undefined ? null : v;
  }

  write(key: string, value: string): void {
    this.data.set(key, value);
    this.writes.set(key, (this.writes.get(key) ?? 0) + 1);
  }
}

const cb = new CountingBackend();
const s4 = new LocalStore(cb);
ensureSeeded(s4, seed);
ok(cb.writes.get('listings') === 1, 'seed listings written in one batch');
ok(s4.listListings().length === 2, 'batch seed keeps every listing');

console.log('BOOTSTRAP TESTS PASSED · ' + n + ' assertions');
