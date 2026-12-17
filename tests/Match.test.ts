import { match, parseBudget, DEFAULT_WEIGHTS } from '../entry/src/main/ets/service/Match';
import { Listing } from '../entry/src/main/ets/model/Listing';
import { Demand } from '../entry/src/main/ets/model/Demand';

function item(id: string, title: string, category: string, price: number, condition: string, campus: string, status: string, createdAt: string): Listing {
  return {
    id: id,
    title: title,
    category: category,
    price: price,
    description: '',
    condition: condition,
    campus: campus,
    meetupLocation: '图书馆门口',
    sellerId: 'U001',
    images: [],
    createdAt: createdAt,
    status: status
  };
}

function demand(text: string, category: string, budget: number | null, condition: string, campus: string): Demand {
  return { id: 'D', text: text, category: category, budget: budget, condition: condition, campus: campus };
}

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

// 预算解析边界（09 文档）
ok(parseBudget('1500') === 1500, 'plain number');
ok(parseBudget('预算 1500 左右') === 1500, 'with 左右');
ok(parseBudget('约1500') === 1500, 'with 约');
ok(parseBudget('面议') === null, '面议 unparseable');
ok(parseBudget('') === null, 'empty unparseable');
ok(parseBudget('abc') === null, 'text unparseable');

const laptop = item('P1', '联想笔记本', '电子产品', 1800, '95新', '东校区', '在售', '2026-11-30 09:00');
const d = demand('想买笔记本电脑', '电子产品', 2000, '9成新', '东校区');

// 硬过滤
ok(match(d, [item('S', '已售笔记本', '电子产品', 900, '95新', '东校区', '已售出', '2026-11-30 09:00')]).length === 0, 'sold excluded');
ok(match(d, [item('C', '台灯', '生活用品', 89, '95新', '东校区', '在售', '2026-11-30 09:00')]).length === 0, 'category mismatch excluded');
ok(match(d, [item('B', '笔记本', '电子产品', 2500, '95新', '东校区', '在售', '2026-11-30 09:00')]).length === 0, 'over budget excluded');
ok(match(d, [item('X', '笔记本', '电子产品', 1800, '95新', '西校区', '在售', '2026-11-30 09:00')]).length === 1, 'cross campus kept');

// 预算缺失/为零不扣分
const noBudget = demand('想买笔记本电脑', '电子产品', null, '9成新', '东校区');
const zeroBudget = demand('想买笔记本电脑', '电子产品', 0, '9成新', '东校区');
ok(match(noBudget, [laptop]).length === 1, 'null budget kept');
ok(match(zeroBudget, [laptop]).length === 1, 'zero budget kept');
ok(match(noBudget, [laptop])[0].score === match(zeroBudget, [laptop])[0].score, 'null and zero same');

// 未填字段不扣分：与填了匹配值同分
const full = demand('想买笔记本电脑', '电子产品', 2000, '95新', '东校区');
const sparse = demand('想买笔记本电脑', '电子产品', 2000, '', '');
ok(match(sparse, [laptop])[0].score === match(full, [laptop])[0].score, 'missing fields no penalty');

// 同分按发布时间新者优先
const older = item('O', '联想笔记本', '电子产品', 1800, '95新', '东校区', '在售', '2026-11-29 09:00');
const tied = match(d, [older, laptop]);
ok(tied[0].itemId === 'P1', 'tie newer first');

// 同义词关键词命中
const r = match(d, [laptop])[0];
ok(r.reasons.join('|').indexOf('命中') >= 0, 'synonym keyword reason');
ok(r.score >= 0 && r.score <= 100, 'score range');
ok(r.reasons.join('|').indexOf('1800') >= 0 && r.reasons.join('|').indexOf('2000') >= 0, 'price reason cites real numbers');

// 成色低于要求应降分
const worse = item('W', '联想笔记本', '电子产品', 1800, '8成新', '东校区', '在售', '2026-11-30 09:00');
ok(match(d, [worse])[0].score < match(d, [laptop])[0].score, 'condition gap lowers score');

// 空列表安全
ok(match(d, []).length === 0, 'empty listings');

// 预算下限（求购页预算范围 min）：低于下限硬排除，未设下限不影响
const withMin: Demand = { id: 'D', text: '想买笔记本电脑', category: '电子产品', budget: 2000, budgetMin: 1000, condition: '9成新', campus: '东校区' };
ok(match(withMin, [item('M', '笔记本', '电子产品', 500, '95新', '东校区', '在售', '2026-11-30 09:00')]).length === 0, 'below min excluded');
ok(match(withMin, [laptop]).length === 1, 'above min kept');
ok(match(d, [item('M', '笔记本', '电子产品', 500, '95新', '东校区', '在售', '2026-11-30 09:00')]).length === 1, 'no min keeps cheap');

// 不能自己匹配自己：需求发布者 = 卖家时排除；别人的商品照常；需求缺 ownerId 时用当前登录人兜底
const mine = item('MINE', '联想笔记本', '电子产品', 1800, '95新', '东校区', '在售', '2026-11-30 09:00'); // sellerId 默认 U001
const others = item('OTHER', '联想笔记本', '电子产品', 1800, '95新', '东校区', '在售', '2026-11-30 09:00');
others.sellerId = 'U002';
const dOwnerU1: Demand = { id: 'D', text: '想买笔记本电脑', category: '电子产品', budget: 2000, condition: '9成新', campus: '东校区', ownerId: 'U001' };
const dOwnerU2: Demand = { id: 'D', text: '想买笔记本电脑', category: '电子产品', budget: 2000, condition: '9成新', campus: '东校区', ownerId: 'U002' };
ok(match(dOwnerU1, [mine]).length === 0, 'own listing excluded by demand.ownerId');
ok(match(dOwnerU1, [others]).length === 1, 'other seller listing kept');
ok(match(dOwnerU2, [mine]).length === 1, 'not excluded when owner is someone else');
ok(match(d, [mine]).length === 1, 'no ownerId and no exclude input keeps legacy behavior');
ok(match(d, [mine], DEFAULT_WEIGHTS, 'U001').length === 0, 'own listing excluded by excludeSellerId fallback');
ok(match(d, [mine], DEFAULT_WEIGHTS, 'U002').length === 1, 'fallback of other uid keeps listing');
ok(match(d, [mine], DEFAULT_WEIGHTS, '').length === 1, 'empty fallback keeps listing');

// 已交易完成的商品（sold 标记）不再参与匹配，哪怕库里 status 仍是「在售」
const soldMark = item('SOLD', '联想笔记本', '电子产品', 1800, '95新', '东校区', '在售', '2026-11-30 09:00');
soldMark.sold = true;
ok(match(d, [soldMark]).length === 0, 'sold flag excluded');

console.log('MATCH TESTS PASSED · ' + n + ' assertions');