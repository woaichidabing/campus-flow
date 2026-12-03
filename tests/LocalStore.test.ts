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

console.log(`ALL TESTS PASSED · ${checks} assertions`);