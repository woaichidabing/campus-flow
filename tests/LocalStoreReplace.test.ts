import { LocalStore, MemoryBackend } from '../entry/src/main/ets/service/LocalStore';
import { Listing } from '../entry/src/main/ets/model/Listing';
import { Trade } from '../entry/src/main/ets/model/Trade';
import { Demand } from '../entry/src/main/ets/model/Demand';
import { Message } from '../entry/src/main/ets/model/Message';

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

function listing(id: string): Listing {
  return {
    id: id,
    title: '商品' + id,
    category: '电子产品',
    price: 100,
    description: '',
    condition: '全新',
    campus: '北京大学',
    meetupLocation: '图书馆门口',
    sellerId: 'U001',
    images: [],
    createdAt: '12-10 10:00',
    status: '在售'
  };
}

function trade(id: string): Trade {
  return { id: id, listingId: 'L1', title: '交易' + id, price: 100, status: '进行中', steps: [] };
}

function demand(id: string): Demand {
  return { id: id, text: '求购' + id, category: '书籍', budget: 30, condition: '不限', campus: '北京大学' };
}

function message(id: string): Message {
  return { id: id, tradeId: 'T1', kind: 'created', title: '交易已发起', body: '', time: '12-10 10:00', read: false };
}

// 商品整体替换：旧数据被覆盖，且落盘后新实例可读
const b1 = new MemoryBackend();
const s1 = new LocalStore(b1);
s1.addListing(listing('L1'));
s1.addListing(listing('L2'));
s1.replaceListings([listing('L9')]);
ok(s1.listListings().length === 1, '替换后只剩新数据');
ok(s1.listListings()[0].id === 'L9', '替换后是新数据');
ok(s1.getListing('L1') === null, '旧商品查不到');
const s1b = new LocalStore(b1);
ok(s1b.listListings().length === 1 && s1b.listListings()[0].id === 'L9', '替换结果已落盘');

// 替换为空数组 = 清空
s1.replaceListings([]);
ok(s1.listListings().length === 0, '替换空数组清空');
ok(new LocalStore(b1).listListings().length === 0, '清空已落盘');

// 替换后返回的仍是副本：外部改动不影响内部
const s2 = new LocalStore(new MemoryBackend());
s2.replaceListings([listing('L1')]);
const copy = s2.listListings();
copy.push(listing('L2'));
ok(s2.listListings().length === 1, 'listListings 返回副本');

// 收藏整体替换
const b3 = new MemoryBackend();
const s3 = new LocalStore(b3);
s3.toggleFavorite('L1');
s3.toggleFavorite('L2');
s3.replaceFavorites(['L9']);
ok(s3.listFavoriteIds().length === 1 && s3.listFavoriteIds()[0] === 'L9', '收藏被替换');
ok(s3.isFavorite('L1') === false, '旧收藏失效');
ok(s3.isFavorite('L9') === true, '新收藏生效');
ok(new LocalStore(b3).listFavoriteIds()[0] === 'L9', '收藏替换已落盘');
s3.replaceFavorites([]);
ok(s3.listFavoriteIds().length === 0, '收藏替换为空');

// 交易 / 求购 / 消息整体替换
const b4 = new MemoryBackend();
const s4 = new LocalStore(b4);
s4.addTrade(trade('T1'));
s4.replaceTrades([trade('T2'), trade('T3')]);
ok(s4.listTrades().length === 2 && s4.listTrades()[0].id === 'T2', '交易被替换');
ok(new LocalStore(b4).listTrades().length === 2, '交易替换已落盘');

s4.addDemand(demand('D1'));
s4.replaceDemands([demand('D2')]);
ok(s4.listDemands().length === 1 && s4.listDemands()[0].id === 'D2', '求购被替换');
ok(s4.lastDemand() !== null && s4.lastDemand()!.id === 'D2', '最近求购指向新数据');
ok(new LocalStore(b4).listDemands().length === 1, '求购替换已落盘');

s4.addMessage(message('M1'));
s4.replaceMessages([message('M2')]);
ok(s4.listMessages().length === 1 && s4.listMessages()[0].id === 'M2', '消息被替换');
ok(new LocalStore(b4).listMessages().length === 1, '消息替换已落盘');

// 替换互不干扰：换商品不影响收藏、校区与常用地点
const b5 = new MemoryBackend();
const s5 = new LocalStore(b5);
s5.toggleFavorite('L1');
s5.setCampus('清华大学');
s5.setMeetupSpot('图书馆大厅');
s5.replaceListings([listing('L9')]);
ok(s5.isFavorite('L1') === true, '替换商品不影响收藏');
ok(s5.getCampus() === '清华大学', '替换商品不影响校区');
ok(s5.getMeetupSpot() === '图书馆大厅', '替换商品不影响常用地点');

// 校区与常用地点按账号隔离：切换作用域后互不干扰
const b6 = new MemoryBackend();
const s6 = new LocalStore(b6);
s6.setScope('U001');
s6.setCampus('北京大学');
s6.setMeetupSpot('图书馆门口');
s6.setScope('U002');
ok(s6.getCampus() === '', '切账号后读不到别人的校区');
ok(s6.getMeetupSpot() === '', '切账号后读不到别人的常用地点');
s6.setCampus('清华大学');
s6.setScope('U001');
ok(s6.getCampus() === '北京大学', '切回账号读回自己的校区');
ok(s6.getMeetupSpot() === '图书馆门口', '切回账号读回自己的常用地点');

// 未登录（空作用域）不读任何账号的偏好
const s7 = new LocalStore(b6);
ok(s7.getCampus() === '', '未登录不读账号校区');
ok(s7.getMeetupSpot() === '', '未登录不读账号常用地点');

console.log('LOCALSTORE REPLACE TESTS PASSED · ' + n + ' assertions');
