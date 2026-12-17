import { Listing } from '../model/Listing';
import { Demand, MatchResult } from '../model/Demand';

/**
 * 智能匹配引擎 v2（05 文档 + 评估数据驱动规则）：硬过滤 → 五维评分 → 稳定排序 → 可核对理由。
 * 纯函数：不碰 UI/存储，宿主可测；权重作为参数暴露，供评估集数据驱动调参。
 */
export interface Weights {
  price: number;
  category: number;
  keyword: number;
  condition: number;
  campus: number;
}

export const DEFAULT_WEIGHTS: Weights = { price: 35, category: 25, keyword: 20, condition: 10, campus: 10 };

/** 预算解析：取文本中第一个数字；面议/无数字返回 null（未设预算）。 */
export function parseBudget(text: string): number | null {
  const m = text.match(/[0-9]+(\.[0-9]+)?/);
  if (m === null) {
    return null;
  }
  return parseFloat(m[0]);
}

const CONDITION_RANK: Map<string, number> = new Map([
  ['全新', 5], ['95新', 4], ['9成新', 3], ['8成新', 2], ['7成新及以下', 1]
]);

/** 关键词词典：canonical → 别名。命中任一别名即记 canonical，保证同义表达可匹配。 */
const KEYWORD_ALIASES: Map<string, string[]> = new Map([
  ['笔记本', ['电脑', '笔记本电脑', 'laptop']],
  ['平板', ['iPad', 'ipad', '平板电脑']],
  ['耳机', ['头戴耳机', '无线耳机', '耳麦']],
  ['台灯', ['桌灯', '学习灯']],
  ['自行车', ['单车', '山地车']],
  ['教材', ['课本', '教科书', '全书', '资料']],
  ['键盘', ['机械键盘']],
  ['显示器', ['屏幕']],
  ['相机', ['拍立得', '微单']],
  ['音箱', ['音响']],
  ['吉他', ['木吉他']],
  ['滑板', ['长板']],
  ['羽毛球拍', ['羽拍']],
  ['乒乓球拍', ['乒拍']],
  ['冰箱', ['小冰箱']],
  ['保温杯', ['水杯', '杯子']],
  ['手机', ['iPhone', 'iphone', '苹果手机']],
  ['瑜伽垫', []],
  ['计算器', ['计算机器']],
  ['书包', ['背包', '双肩包']]
]);

export function tokensOf(text: string): string[] {
  const found: string[] = [];
  KEYWORD_ALIASES.forEach((aliases: string[], canonical: string) => {
    let hit = text.indexOf(canonical) >= 0;
    for (const a of aliases) {
      if (text.indexOf(a) >= 0) {
        hit = true;
      }
    }
    if (hit) {
      found.push(canonical);
    }
  });
  const words = text.match(/[A-Za-z][A-Za-z0-9]+/g);
  if (words !== null) {
    for (const w of words) {
      const lw = w.toLowerCase();
      if (found.indexOf(lw) < 0) {
        found.push(lw);
      }
    }
  }
  return found;
}

function conditionRank(c: string): number {
  const r = CONDITION_RANK.get(c);
  return r === undefined ? 0 : r;
}

function timeKey(createdAt: string): string {
  return createdAt === '刚刚' ? '9999-12-31 23:59' : createdAt;
}

export function budgetValid(budget: number | null): boolean {
  return budget !== null && budget > 0;
}

export function match(demand: Demand, listings: Listing[], weights: Weights = DEFAULT_WEIGHTS, excludeSellerId: string = ''): MatchResult[] {
  const demandTokens = tokensOf(demand.text);
  // 不能自己匹配自己：需求发布者优先取 demand.ownerId，缺省用调用方传入的当前登录 uid 兜底
  const ownerId = demand.ownerId !== undefined && demand.ownerId.length > 0 ? demand.ownerId : excludeSellerId;
  const results: MatchResult[] = [];
  for (const item of listings) {
    // 门票：在售（未被交易完成）+ 不是本人发布 + 品类一致 + 预算内（预算未设不作要求）
    if (item.status !== '在售' || item.sold === true) {
      continue;
    }
    if (ownerId.length > 0 && item.sellerId === ownerId) {
      continue;
    }
    if (demand.category.length > 0 && item.category !== demand.category) {
      continue;
    }
    if (budgetValid(demand.budget) && item.price > (demand.budget as number)) {
      continue;
    }
    const min = demand.budgetMin === undefined ? 0 : demand.budgetMin;
    if (min > 0 && item.price < min) {
      continue;
    }

    const reasons: string[] = [];
    reasons.push('商品类别一致（' + item.category + '）');

    // 价格：预算内余量越大分越高；未设预算不扣分
    let p = 1;
    if (budgetValid(demand.budget)) {
      const ratio = item.price / (demand.budget as number);
      p = 0.6 + 0.4 * (1 - ratio);
      reasons.push('价格符合预算 ¥' + item.price + '≤¥' + (demand.budget as number));
    } else {
      reasons.push('未设预算，价格不作要求');
    }

    // 关键词：需求词命中比例；提取不到词不扣分
    const itemTokens = tokensOf(item.title + ' ' + item.description);
    const hits: string[] = [];
    for (const t of demandTokens) {
      if (itemTokens.indexOf(t) >= 0) {
        hits.push(t);
      }
    }
    // v2 规则（评估数据驱动）：需求有词但零命中 = 意图不符，排除。
    // v1 中零命中商品靠价格/校区高分挤进 top3，P@3 仅 0.392。
    if (demandTokens.length > 0 && hits.length === 0) {
      continue;
    }
    let k = 1;
    if (demandTokens.length > 0) {
      k = hits.length / demandTokens.length;
      reasons.push('标题/描述命中『' + hits.join('、') + '』');
    } else {
      reasons.push('未提取到关键词，不作要求');
    }

    // 成色：达到要求满分，每低一档扣 25%；未作要求不扣分
    let c = 1;
    if (demand.condition.length > 0) {
      const gap = conditionRank(demand.condition) - conditionRank(item.condition);
      if (gap <= 0) {
        reasons.push('成色符合要求（' + item.condition + '）');
      } else {
        c = Math.max(0, 1 - 0.25 * gap);
        reasons.push('成色低于要求（' + item.condition + ' < ' + demand.condition + '）');
      }
    } else {
      reasons.push('未作成色要求');
    }

    // 校区：同校区满分，跨校区降分但不排除；未指定不扣分
    let camp = 1;
    if (demand.campus.length > 0) {
      if (item.campus === demand.campus) {
        reasons.push('同校区可面交');
      } else {
        camp = 0.2;
        reasons.push('跨校区（' + item.campus + '），面交需协商');
      }
    } else {
      reasons.push('未指定校区');
    }

    const score = Math.round(weights.price * p + weights.category * 1 + weights.keyword * k + weights.condition * c + weights.campus * camp);
    results.push({ itemId: item.id, score: score, reasons: reasons });
  }

  const timeKeys: Map<string, string> = new Map();
  for (const x of listings) {
    timeKeys.set(x.id, timeKey(x.createdAt));
  }
  results.sort((a: MatchResult, b: MatchResult) => {
    if (a.score !== b.score) {
      return b.score - a.score;
    }
    const kaRaw = timeKeys.get(a.itemId);
    const kbRaw = timeKeys.get(b.itemId);
    const ka = kaRaw === undefined ? '' : kaRaw;
    const kb = kbRaw === undefined ? '' : kbRaw;
    if (ka !== kb) {
      return ka < kb ? 1 : -1;
    }
    return a.itemId < b.itemId ? -1 : 1;
  });
  return results;
}