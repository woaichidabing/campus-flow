/**
 * 分享文案纯函数：详情页「分享」把商品信息复制到剪贴板。
 * 纯函数、不依赖 UI，便于宿主单测。
 */

/** 标题为空时的占位名，避免文案以「】」开头。 */
const FALLBACK_NAME: string = '闲置好物';

/**
 * 生成剪贴板文案：「【校园闲置】标题 ¥价格 · 地点面交」。
 * 价格非正数或 NaN 时不显示价格段；地点为空时不显示地点段；标题与地点前后空格裁掉。
 */
export function shareText(title: string, price: number, meetup: string): string {
  const name = title.trim().length > 0 ? title.trim() : FALLBACK_NAME;
  let out: string = '【校园闲置】' + name;
  if (!isNaN(price) && price > 0) {
    out += ' ¥' + price;
  }
  const spot = meetup.trim();
  if (spot.length > 0) {
    out += ' · ' + spot + '面交';
  }
  return out;
}
