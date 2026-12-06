import {
  filterByCategory, pickFavorites, profileStats, filterTrades, ownListings, searchListings, PAGE_SIZE
} from '../entry/src/main/ets/service/Query';
import { Listing } from '../entry/src/main/ets/model/Listing';
import { Trade } from '../entry/src/main/ets/model/Trade';

function item(id: string, category: string): Listing {
  return {
    id: id,
    title: 't' + id,
    category: category,
    price: 1,
    description: '',
    condition: '9成新',
    campus: '北京大学',
    meetupLocation: '图书馆门口',
    sellerId: 'U001',
    images: [],
    createdAt: '刚刚',
    status: '在售'
  };
}

const list: Listing[] = [
  item('A', '电子产品'),
  item('B', '生活用品'),
  item('C', '电子产品'),
  item('D', '其他')
];

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

// 空串与「全部」返回全量
ok(filterByCategory(list, '').length === 4, 'empty category returns all');
ok(filterByCategory(list, '全部').length === 4, 'ALL returns all');
// 精确匹配品类
ok(filterByCategory(list, '电子产品').map((x: Listing) => x.id).join(',') === 'A,C', 'exact match keeps order');
ok(filterByCategory(list, '生活用品').length === 1, 'single match');
// 无匹配返回空数组而非 null
ok(filterByCategory(list, '学习用品').length === 0, 'no match returns empty');
// 不修改入参
ok(list.length === 4, 'input not mutated');
// 空列表安全
ok(filterByCategory([], '电子产品').length === 0, 'empty input safe');

// 收藏列表：按收藏先后倒序（最近收藏在前），跳过已不存在的 id
ok(pickFavorites(list, ['C', 'A']).map((x: Listing) => x.id).join(',') === 'A,C', 'favorites newest first');
ok(pickFavorites(list, ['A', 'Z']).map((x: Listing) => x.id).join(',') === 'A', 'unknown id skipped');
ok(pickFavorites(list, []).length === 0, 'no favorites -> empty');
ok(pickFavorites([], ['A']).length === 0, 'empty listings safe');
ok(pickFavorites(list, ['A']).length === 1, 'input not mutated');
// 分页常量：收藏页每页条数
ok(PAGE_SIZE === 5, 'page size 5');

// 个人中心统计：发布=本人商品数，收藏=仍存在的收藏数（与收藏页列表一致），交易=透传
function itemOf(id: string, category: string, sellerId: string): Listing {
  const it = item(id, category);
  it.sellerId = sellerId;
  return it;
}
const mine: Listing[] = [
  itemOf('A', '电子产品', 'U001'),
  itemOf('B', '生活用品', 'U002'),
  itemOf('C', '电子产品', 'U001')
];
const s1 = profileStats(mine, ['C', 'A'], 'U001', 0);
ok(s1.publish === 2, 'publish counts own listings only');
ok(s1.favorite === 2, 'favorite counts existing favorites');
ok(s1.trade === 0, 'trade passthrough zero');
const s2 = profileStats(mine, ['A', 'Z'], 'U001', 3);
ok(s2.favorite === 1, 'favorite skips missing id');
ok(s2.trade === 3, 'trade passthrough value');
const s3 = profileStats(mine, [], 'U002', 0);
ok(s3.publish === 1, 'publish counts other seller');
ok(s3.favorite === 0, 'no favorites -> zero');
const s4 = profileStats([], [], 'U001', 0);
ok(s4.publish === 0 && s4.favorite === 0 && s4.trade === 0, 'empty safe');
ok(mine.length === 3, 'input not mutated');

// 交易筛选：全部返回全量副本，进行中/已完成精确匹配 status
function trade(id: string, status: string): Trade {
  return {
    id: id,
    listingId: 'L001',
    title: 't' + id,
    price: 1,
    status: status,
    steps: []
  };
}
const trades: Trade[] = [trade('T1', '进行中'), trade('T2', '已完成'), trade('T3', '进行中')];
ok(filterTrades(trades, '全部').length === 3, 'ALL returns all trades');
ok(filterTrades(trades, '进行中').map((x: Trade) => x.id).join(',') === 'T1,T3', 'ongoing keeps order');
ok(filterTrades(trades, '已完成').length === 1, 'done filter');
ok(filterTrades(trades, '未知').length === 0, 'unknown tab returns empty');
ok(filterTrades([], '进行中').length === 0, 'empty trades safe');
ok(trades.length === 3, 'trades input not mutated');

// 我的发布：只留本人商品，最新发布在前（存储按时间追加，故倒序）
const pub: Listing[] = [
  itemOf('A', '电子产品', 'U001'),
  itemOf('B', '生活用品', 'U002'),
  itemOf('C', '电子产品', 'U001')
];
ok(ownListings(pub, 'U001').map((x: Listing) => x.id).join(',') === 'C,A', 'own listings newest first');
ok(ownListings(pub, 'U002').length === 1, 'only own seller');
ok(ownListings(pub, 'U999').length === 0, 'no own listings -> empty');
ok(ownListings([], 'U001').length === 0, 'empty listings safe');
ok(pub.length === 3, 'own listings input not mutated');

// 首页搜索：匹配标题/描述/品类，忽略大小写与首尾空格；空关键词返回全量副本
function searchable(id: string, title: string, category: string, description: string): Listing {
  const it = item(id, category);
  it.title = title;
  it.description = description;
  return it;
}
const shop: Listing[] = [
  searchable('L1', '联想笔记本', '电子产品', '使用不到一年，成色很好'),
  searchable('L2', '索尼耳机', '电子产品', '降噪很好'),
  searchable('L3', '台灯 学习用', '生活用品', '宿舍用')
];
ok(searchListings(shop, '').length === 3, 'empty keyword returns all');
ok(searchListings(shop, '   ').length === 3, 'blank keyword returns all');
ok(searchListings(shop, '耳机').map((x: Listing) => x.id).join(',') === 'L2', 'match title');
ok(searchListings(shop, '降噪').map((x: Listing) => x.id).join(',') === 'L2', 'match description');
ok(searchListings(shop, '生活用品').map((x: Listing) => x.id).join(',') === 'L3', 'match category');
ok(searchListings(shop, '  笔记本 ').map((x: Listing) => x.id).join(',') === 'L1', 'trims keyword');
ok(searchListings(shop, 'SONY').length === 0, 'no match returns empty');
ok(searchListings(shop, '联想').length === 1 && shop.length === 3, 'search input not mutated');
ok(searchListings([], '耳机').length === 0, 'empty shop safe');
const en: Listing[] = [searchable('L9', 'MacBook Pro', '电子产品', '')];
ok(searchListings(en, 'macbook').length === 1, 'case insensitive');

console.log('QUERY TESTS PASSED · ' + n + ' assertions');