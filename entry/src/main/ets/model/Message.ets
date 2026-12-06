/**
 * 消息模型 —— 交易动态消息（发起 / 预约 / 完成）。
 * 纯类型文件：不引用资源、不含数据，保证可被测试目标直接编译。
 */
export interface Message {
  id: string;
  /** 关联交易 id，点击消息可进交易管理页 */
  tradeId: string;
  /** 消息类型：created / booked / done */
  kind: string;
  title: string;
  body: string;
  /** 时间文案「MM-DD HH:mm」，与交易时间线同格式 */
  time: string;
  read: boolean;
}

/** 交易已发起 */
export const MSG_CREATED: string = 'created';
/** 已预约面交 */
export const MSG_BOOKED: string = 'booked';
/** 交易已完成 */
export const MSG_DONE: string = 'done';
