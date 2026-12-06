import { Listing } from '../model/Listing';
import { Trade, TRADE_ALL } from '../model/Trade';
import { CATEGORY_ALL } from '../data/Categories';

/** 分类筛选纯函数：空串/「全部」返回全量副本，其余精确匹配，保持原顺序。 */
export function filterByCategory(list: Listing[], category: string): Listing[] {
  if (category.length === 0 || category === CATEGORY_ALL) {
    return list.slice();
  }
  return list.filter((x: Listing) => x.category === category);
}

/** 收藏页每页条数：超出才出现「更多 >」。 */
export const PAGE_SIZE: number = 5;

/**
 * 收藏列表纯函数：按收藏先后倒序（最近收藏在前），跳过已不存在的 id。
 * favIds 为 LocalStore 的收藏顺序（追加写），故倒序即最近收藏在前。
 */
export function pickFavorites(list: Listing[], favIds: string[]): Listing[] {
  const out: Listing[] = [];
  for (let i = favIds.length - 1; i >= 0; i--) {
    for (const x of list) {
      if (x.id === favIds[i]) {
        out.push(x);
      }
    }
  }
  return out;
}

/** 个人中心三列统计。 */
export interface ProfileStats {
  publish: number;
  favorite: number;
  trade: number;
}

/**
 * 个人中心统计纯函数：发布=本人商品数；收藏=仍存在的收藏数（与收藏页列表口径一致）；
 * 交易=透传（当前无交易模型，恒传 0）。
 */
export function profileStats(list: Listing[], favIds: string[], userId: string, tradeCount: number): ProfileStats {
  let publish = 0;
  for (const x of list) {
    if (x.sellerId === userId) {
      publish++;
    }
  }
  return {
    publish: publish,
    favorite: pickFavorites(list, favIds).length,
    trade: tradeCount
  };
}

/** 交易筛选纯函数：「全部」返回全量副本，其余按 status 精确匹配，保持原顺序。 */
export function filterTrades(list: Trade[], tab: string): Trade[] {
  if (tab.length === 0 || tab === TRADE_ALL) {
    return list.slice();
  }
  return list.filter((x: Trade) => x.status === tab);
}

/** 我的发布：只留本人商品，最新发布在前（存储按时间追加，故倒序）。 */
export function ownListings(list: Listing[], userId: string): Listing[] {
  const out: Listing[] = [];
  for (let i = list.length - 1; i >= 0; i--) {
    if (list[i].sellerId === userId) {
      out.push(list[i]);
    }
  }
  return out;
}

/** 首页搜索：关键词匹配标题/描述/品类，忽略大小写与首尾空格；空关键词返回全量副本。 */
export function searchListings(list: Listing[], keyword: string): Listing[] {
  const key = keyword.trim().toLowerCase();
  if (key.length === 0) {
    return list.slice();
  }
  return list.filter((x: Listing) => {
    return x.title.toLowerCase().indexOf(key) >= 0
      || x.description.toLowerCase().indexOf(key) >= 0
      || x.category.toLowerCase().indexOf(key) >= 0;
  });
}
