import { Listing } from '../model/Listing';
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
