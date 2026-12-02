import { Listing } from '../model/Listing';
import { CATEGORY_ALL } from '../data/Categories';

/** 分类筛选纯函数：空串/「全部」返回全量副本，其余精确匹配，保持原顺序。 */
export function filterByCategory(list: Listing[], category: string): Listing[] {
  if (category.length === 0 || category === CATEGORY_ALL) {
    return list.slice();
  }
  return list.filter((x: Listing) => x.category === category);
}