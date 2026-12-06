/**
 * 校区与交易地点推荐 —— 视觉基准第 9 屏。
 * 纯数据，不含资源引用（图片在页面层按校名映射），便于宿主单测直接加载。
 */
export interface CampusSpot {
  name: string;
  reason: string;
  /** 图标色：'blue' | 'green'，参考图为蓝绿交替 */
  tone: string;
}

export interface CampusInfo {
  name: string;
  spots: CampusSpot[];
}

/** 推荐地点图标色：蓝绿交替（参考图第 9 屏） */
export const TONE_BLUE = 'blue';
export const TONE_GREEN = 'green';

/** 默认校区，排第一；首页定位行未设置时回落到这里 */
export const DEFAULT_CAMPUS = '北京大学';

export const CAMPUSES: CampusInfo[] = [
  {
    name: '北京大学',
    spots: [
      { name: '图书馆门口', reason: '人流量大', tone: TONE_BLUE },
      { name: '学生生活中心', reason: '交通便利', tone: TONE_GREEN },
      { name: '宿舍区快递点', reason: '方便快递', tone: TONE_BLUE }
    ]
  },
  {
    name: '清华大学',
    spots: [
      { name: '图书馆大厅', reason: '人流量大', tone: TONE_BLUE },
      { name: '紫荆学生公寓', reason: '交通便利', tone: TONE_GREEN },
      { name: '校内快递服务点', reason: '方便快递', tone: TONE_BLUE }
    ]
  }
];

