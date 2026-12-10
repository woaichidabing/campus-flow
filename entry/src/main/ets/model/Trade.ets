/**
 * 交易模型 —— 字段对齐参考图第 7 屏（交易管理）。
 * 一条交易 = 固定四步时间线（发布商品 → 买家已联系 → 交易进行中 → 交易完成）+ 关联商品快照。
 */
export interface TradeStep {
  label: string;
  /** 时间文案，空串表示不显示 */
  time: string;
  /** 副文案（如「请按约定时间面交」），空串表示不显示 */
  note: string;
  /** 'done' 已达成（绿点）| 'current' 当前态（蓝底白勾）| 'todo' 未达成（灰圈） */
  state: string;
}

export interface Trade {
  id: string;
  listingId: string;
  title: string;
  price: number;
  /** '进行中' | '已完成' */
  status: string;
  steps: TradeStep[];
  /** 云端返回：买家 uid（本地种子无此字段） */
  buyerId?: string;
  /** 云端返回：卖家 uid（本地种子无此字段） */
  sellerId?: string;
}

/** 交易状态常量：页面与纯函数共用，避免散落字面量。 */
export const TRADE_ONGOING: string = '进行中';
export const TRADE_DONE: string = '已完成';
export const TRADE_ALL: string = '全部';

/** 时间线节点三态常量。 */
export const STEP_DONE: string = 'done';
export const STEP_CURRENT: string = 'current';
export const STEP_TODO: string = 'todo';
