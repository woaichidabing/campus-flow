/**
 * 设计令牌 —— 来源：10-UI设计基准.md（用户确认的参考图）
 * 全站共用，禁止在页面里写死色值。
 */
export class Theme {
  // 主色 科技蓝
  static readonly PRIMARY: string = '#3478F6';
  static readonly PRIMARY_LIGHT: string = '#EAF1FE';
  // 辅助色 校园绿
  static readonly GREEN: string = '#398982';
  static readonly GREEN_LIGHT: string = '#E8F4F1';
  // 背景与卡片
  static readonly BG: string = '#F4F8FF';
  static readonly CARD: string = '#FFFFFF';
  static readonly FILL: string = '#F1F5FE';
  static readonly DIVIDER: string = '#E6EDF7';
  // 文字
  static readonly TEXT_MAIN: string = '#1A2233';
  static readonly TEXT_SUB: string = '#6B7686';
  static readonly TEXT_WEAK: string = '#9AA4B2';
  // 语义色
  static readonly PRICE_RED: string = '#E23A2E';
  static readonly FAV_RED: string = '#F0334A';
  // 收藏页底部「更多 >」（取自参考图第 6 屏实测色，与首页灰色「更多」不同）
  static readonly MORE_TEXT: string = '#7E6757';
  // 首页三入口图标色（橙/绿/蓝）
  static readonly ORANGE: string = '#F59E0B';
  static readonly ORANGE_LIGHT: string = '#FFF3E6';
  // Banner 渐变
  static readonly BANNER_FROM: string = '#3E7BF7';
  static readonly BANNER_TO: string = '#5AA7FF';

  // 圆角
  static readonly R_PILL: number = 22;
  static readonly R_BANNER: number = 16;
  static readonly R_CARD: number = 12;
  static readonly R_CHIP: number = 8;

  // 页面边距与区块间距
  static readonly PAGE_GAP: number = 16;
  static readonly SECTION_GAP: number = 16;

  // 卡片阴影（极淡）
  static readonly SHADOW_COLOR: string = 'rgba(52,120,246,0.06)';
}