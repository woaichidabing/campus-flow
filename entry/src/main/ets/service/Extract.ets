import { Demand } from '../model/Demand';
import { tokensOf, parseBudget } from './Match';

/**
 * 06 文档第一阶段：词典规则提取，不调 AI。
 * 提取结果在求购页展示给用户确认；识别不到品类返回空串（匹配时不限品类）。
 */
const CANON_CATEGORY: Map<string, string> = new Map([
  ['笔记本', '电子产品'], ['平板', '电子产品'], ['耳机', '电子产品'], ['键盘', '电子产品'],
  ['显示器', '电子产品'], ['相机', '电子产品'], ['音箱', '电子产品'], ['手机', '电子产品'],
  ['教材', '学习用品'], ['书包', '学习用品'], ['计算器', '学习用品'],
  ['台灯', '生活用品'], ['自行车', '生活用品'], ['冰箱', '生活用品'], ['保温杯', '生活用品'],
  ['瑜伽垫', '生活用品'], ['羽毛球拍', '生活用品'], ['乒乓球拍', '生活用品'],
  ['吉他', '其他'], ['滑板', '其他']
]);

/** 品类识别：纸质本/本子优先归学习用品，消歧"笔记本"；其余按词典 canonical 映射。 */
export function extractCategory(text: string): string {
  if (text.indexOf('纸质') >= 0 || text.indexOf('本子') >= 0) {
    return '学习用品';
  }
  const tokens = tokensOf(text);
  for (const t of tokens) {
    const c = CANON_CATEGORY.get(t);
    if (c !== undefined) {
      return c;
    }
  }
  return '';
}

/** 求购页表单快照（参考图第 4 屏字段）。 */
export interface WantForm {
  text: string;
  other: string;
  minText: string;
  maxText: string;
  condition: string;
  campus: string;
}

/** 求购文本合并：我想买 + 其他要求，供预览与 buildDemand 共用。 */
export function mergeWantText(text: string, other: string): string {
  return (text.trim() + ' ' + other.trim()).trim();
}

/** 表单 → 结构化需求：上限输入优先、留空回退文本预算解析；"不限"成色归空串。 */
export function buildDemand(form: WantForm, id: string): Demand {
  const text = mergeWantText(form.text, form.other);
  const max = Number(form.maxText);
  let budget: number | null = null;
  if (form.maxText.trim().length > 0 && !isNaN(max) && max > 0) {
    budget = max;
  } else {
    budget = parseBudget(text);
  }
  const min = Number(form.minText);
  const budgetMin = form.minText.trim().length > 0 && !isNaN(min) && min > 0 ? min : 0;
  return {
    id: id,
    text: text,
    category: extractCategory(text),
    budget: budget,
    budgetMin: budgetMin,
    condition: form.condition === '不限' ? '' : form.condition,
    campus: form.campus
  };
}