import { Listing } from '../model/Listing';

/** 当前登录用户与发布默认值（第一闭环无登录体系，集中常量避免散落字面量）。 */
export const CURRENT_USER_ID = 'U001';
export const CURRENT_USER_NAME = '校园小达人';
export const CURRENT_USER_STUDENT_ID = '2024001234';
export const DEFAULT_CAMPUS = '北京大学';
export const DEFAULT_MEETUP = '图书馆门口';

/** 卖家昵称映射：数据层知识，页面只调用不内置。 */
export function sellerNameOf(id: string): string {
  if (id === CURRENT_USER_ID) {
    return CURRENT_USER_NAME;
  }
  if (id === 'U002') {
    return '耳机发烧友';
  }
  return '校园用户';
}

/**
 * 按 id 取种子图。Resource 含编译期资源 id，跨构建会失效，
 * 故持久化数据里的 images 不可信，启动时一律用本函数重新绑定。
 */
export function seedImagesOf(id: string): Resource[] {
  for (const s of SEED_LISTINGS) {
    if (s.id === id) {
      return s.images;
    }
  }
  return [];
}

/** 首页推荐位种子数据（与参考图一致：联想笔记本 / 索尼耳机）。仅主模块使用。 */
export const SEED_LISTINGS: Listing[] = [
  {
    id: 'L001',
    title: '联想笔记本',
    category: '电子产品',
    price: 1800,
    description: '使用不到一年，成色很好，支持面交。',
    condition: '95新',
    campus: '北京大学',
    meetupLocation: '学生公寓3号楼',
    sellerId: 'U001',
    images: [$r('app.media.product_laptop')],
    createdAt: '2026-11-30 09:00',
    status: '在售'
  },
  {
    id: 'L002',
    title: '索尼耳机',
    category: '电子产品',
    price: 599,
    description: '头戴式降噪耳机，配件齐全。',
    condition: '9成新',
    campus: '北京大学',
    meetupLocation: '图书馆门口',
    sellerId: 'U002',
    images: [$r('app.media.product_headphones')],
    createdAt: '2026-11-30 10:30',
    status: '在售'
  }
];