/**
 * 发布页图片槽位纯函数：追加去重、上限截断、按位置移除。
 * 纯函数、返回新数组不改入参，便于宿主单测。
 */

/** 最多可选图片数，与发布页「（最多9张）」文案一致。 */
export const MAX_IMAGES: number = 9;

/**
 * 把新选中的图片并入已有列表：保序、去重、忽略空串，总数不超过 max。
 * max <= 0 时返回空数组。
 */
export function appendImages(current: string[], added: string[], max: number): string[] {
  if (max <= 0) {
    return [];
  }
  const out: string[] = [];
  for (const c of current) {
    if (c.length > 0 && !out.includes(c)) {
      out.push(c);
    }
  }
  for (const a of added) {
    if (a.length > 0 && !out.includes(a)) {
      out.push(a);
    }
  }
  return out.length > max ? out.slice(0, max) : out;
}

/** 移除指定位置的图片；下标越界时返回原内容的副本。 */
export function removeImageAt(current: string[], index: number): string[] {
  if (index < 0 || index >= current.length) {
    return current.slice();
  }
  const out: string[] = current.slice();
  out.splice(index, 1);
  return out;
}
