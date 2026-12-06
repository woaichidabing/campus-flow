import * as assert from 'node:assert';
import { LocalStore, MemoryBackend } from '../entry/src/main/ets/service/LocalStore';
import { Listing } from '../entry/src/main/ets/model/Listing';

function sample(id: string, title: string, price: number): Listing {
  return {
    id: id,
    title: title,
    category: '电子产品',
    price: price,
    description: '测试描述',
    condition: '95新',
    campus: '北京大学',
    meetupLocation: '图书馆门口',
    sellerId: 'U001',
    images: [],
    createdAt: '2026-12-02 10:00',
    status: '在售'
  };
}

let checks = 0;
function ok(cond: boolean, msg: string): void {
  assert.strictEqual(cond, true, msg);
  checks++;
}

// 切片A：发布后能浏览、能按 id 读到完整字段
const store = new LocalStore(new MemoryBackend());
store.addListing(sample('L100', '测试笔记本', 1200));
ok(store.listListings().length === 1, '发布后列表应有1条');
ok(store.listListings()[0].id === 'L100', '列表应返回刚发布的商品');
const got = store.getListing('L100');
ok(got !== null, '应能按 id 取到商品');
ok(got!.title === '测试笔记本', '标题应原样保存');
ok(got!.price === 1200, '价格应原样保存');
ok(store.getListing('不存在') === null, '不存在的 id 应返回 null');

// 切片B：收藏可切换
ok(store.isFavorite('L100') === false, '默认未收藏');
store.toggleFavorite('L100');
ok(store.isFavorite('L100') === true, '切换后应已收藏');
store.toggleFavorite('L100');
ok(store.isFavorite('L100') === false, '再切换应取消收藏');

// 切片B：重启后数据与收藏仍在（同一后端新建实例模拟重启）
const backend = new MemoryBackend();
const s1 = new LocalStore(backend);
s1.addListing(sample('L200', '持久化测试', 88));
s1.toggleFavorite('L200');
const s2 = new LocalStore(backend);
ok(s2.listListings().length === 1, '重启后商品应保留');
ok(s2.getListing('L200')!.price === 88, '重启后字段应完整');
ok(s2.isFavorite('L200') === true, '重启后收藏状态应保留');

// 切片C：求购需求持久化（发布求购 → 匹配页/后续求购 tab 复用）
import { Demand } from '../entry/src/main/ets/model/Demand';
const db = new MemoryBackend();
const ds1 = new LocalStore(db);
ok(ds1.lastDemand() === null, 'empty demands -> null');
const dm: Demand = { id: 'D1', text: '想买台灯', category: '生活用品', budget: 100, condition: '', campus: '北京大学' };
ds1.addDemand(dm);
ok(ds1.listDemands().length === 1, 'demand added');
ok(ds1.lastDemand()!.id === 'D1', 'lastDemand returns newest');
const ds2 = new LocalStore(db);
ok(ds2.listDemands().length === 1 && ds2.lastDemand()!.budget === 100, 'demands survive restart');

// 切片D：交易可新增、可按 id 更新，且更新结果重启后保留
import { Trade, TradeStep } from '../entry/src/main/ets/model/Trade';
const tb = new MemoryBackend();
const ts1 = new LocalStore(tb);
const step: TradeStep = { label: '发布商品', time: '12-05 09:05', note: '', state: 'done' };
const trade1: Trade = { id: 'T100', listingId: 'L100', title: '测试笔记本', price: 1200, status: '进行中', steps: [step] };
ts1.addTrade(trade1);
ok(ts1.listTrades().length === 1, 'trade added');
const trade2: Trade = { id: 'T100', listingId: 'L100', title: '测试笔记本', price: 1200, status: '已完成', steps: [step] };
ok(ts1.updateTrade(trade2) === true, 'update existing trade returns true');
ok(ts1.listTrades()[0].status === '已完成', 'update replaces status');
ok(ts1.listTrades().length === 1, 'update does not duplicate');
const ghost: Trade = { id: 'T999', listingId: 'L100', title: '不存在', price: 1, status: '进行中', steps: [step] };
ok(ts1.updateTrade(ghost) === false, 'update unknown id returns false');
ok(ts1.listTrades().length === 1, 'unknown update does not insert');
const ts2 = new LocalStore(tb);
ok(ts2.listTrades()[0].status === '已完成', 'trade update survives restart');

// 切片E：当前校区可读可写，且重启后保留（首页定位行与校园信息页共用）
const cb = new MemoryBackend();
const cs1 = new LocalStore(cb);
ok(cs1.getCampus() === '', '未设置校区时返回空串');
cs1.setCampus('清华大学');
ok(cs1.getCampus() === '清华大学', '设置后立即可读');
const cs2 = new LocalStore(cb);
ok(cs2.getCampus() === '清华大学', '校区重启后保留');
cs1.setCampus('');
ok(cs2.getCampus() === '', '同一后端读取的是最新值');

// 切片F：常用面交地点（校园信息页点选后落库，交易页预约面交时预填）
const sb = new MemoryBackend();
const ss1 = new LocalStore(sb);
ok(ss1.getMeetupSpot() === '', '未选地点时返回空串');
ss1.setMeetupSpot('图书馆门口');
ok(ss1.getMeetupSpot() === '图书馆门口', '点选后立即可读');
const ss2 = new LocalStore(sb);
ok(ss2.getMeetupSpot() === '图书馆门口', '地点重启后保留');

console.log(`ALL TESTS PASSED · ${checks} assertions`);