/**
 * 商品模型 —— 字段对齐 04-核心数据结构初稿.md。
 * 纯类型文件：不引用资源、不含数据，保证可被测试目标直接编译。
 */
export interface Listing {
  id: string;
  title: string;
  category: string;
  price: number;
  description: string;
  condition: string;
  campus: string;
  meetupLocation: string;
  sellerId: string;
  /** 商品图：种子商品用打包资源（Resource），用户发布用本地图片 URI（string） */
  images: ResourceStr[];
  createdAt: string;
  status: string;
}