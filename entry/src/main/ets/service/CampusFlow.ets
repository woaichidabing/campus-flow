import { CAMPUSES, CampusInfo, CampusSpot, DEFAULT_CAMPUS } from '../data/Campus';

/**
 * 校园信息页的纯逻辑：取校区、取推荐地点、切换到下一个校区。
 * 不依赖存储与 UI，切换校区的规则只在这里定义一次。
 */

/** 按校名取校区；未知校名返回 null，不抛异常。 */
export function campusOf(name: string): CampusInfo | null {
  for (let i = 0; i < CAMPUSES.length; i++) {
    if (CAMPUSES[i].name === name) {
      return CAMPUSES[i];
    }
  }
  return null;
}

/** 推荐地点副本：外部改动不会污染源数据；未知校区返回空数组。 */
export function spotsOf(name: string): CampusSpot[] {
  const info = campusOf(name);
  if (info === null) {
    return [];
  }
  const out: CampusSpot[] = [];
  for (let i = 0; i < info.spots.length; i++) {
    const s = info.spots[i];
    const copy: CampusSpot = { name: s.name, reason: s.reason, tone: s.tone };
    out.push(copy);
  }
  return out;
}

/** 循环切到下一个校区；未知或空值回落到默认校区。 */
export function nextCampusName(current: string): string {
  for (let i = 0; i < CAMPUSES.length; i++) {
    if (CAMPUSES[i].name === current) {
      return CAMPUSES[(i + 1) % CAMPUSES.length].name;
    }
  }
  return DEFAULT_CAMPUS;
}

/** 常用面交地点展示值：已保存则用保存值（可来自其他校区），未设置回落当前校区首个推荐；都没有返回空串。 */
export function meetupSpotLabel(saved: string, spots: CampusSpot[]): string {
  if (saved.length > 0) {
    return saved;
  }
  return spots.length > 0 ? spots[0].name : '';
}

/** 地点是否在推荐列表内：用于选中高亮与「来自其他校区」提示。 */
export function isSpotListed(name: string, spots: CampusSpot[]): boolean {
  for (let i = 0; i < spots.length; i++) {
    if (spots[i].name === name) {
      return true;
    }
  }
  return false;
}
