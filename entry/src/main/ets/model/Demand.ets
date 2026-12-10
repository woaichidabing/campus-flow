/** 求购需求模型 —— 字段对齐 04/05 文档；匹配引擎只吃结构化需求，口语提取属后续功能。 */
export interface Demand {
  id: string;
  text: string;
  category: string;
  /** null 或 <=0 表示未设预算，不作要求 */
  budget: number | null;
  /** 预算下限（求购页预算范围 min）；0 或未填表示无下限要求 */
  budgetMin?: number;
  condition: string;
  campus: string;
  /** 云端返回：发布者 uid（本地种子无此字段） */
  ownerId?: string;
  /** 云端返回：发布者昵称 */
  ownerName?: string;
  /** 云端返回：发布时间文案 */
  createdAt?: string;
}

/** 匹配结果：总分 0-100 + 可核对理由。 */
export interface MatchResult {
  itemId: string;
  score: number;
  reasons: string[];
}