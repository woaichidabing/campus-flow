/** 分类集合：发布选择器与分类页 tab 共用，避免两处字面量漂移。 */
export const CATEGORY_ALL = '全部';
export const CATEGORIES: string[] = ['电子产品', '学习用品', '生活用品', '其他'];
export const CATEGORY_TABS: string[] = [CATEGORY_ALL].concat(CATEGORIES);