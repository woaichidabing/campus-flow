import { filterByCategory, pickFavorites, profileStats, PAGE_SIZE } from '../entry/src/main/ets/service/Query';
import { Listing } from '../entry/src/main/ets/model/Listing';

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

console.log('QUERY TESTS PASSED · ' + n + ' assertions');