/**
 * 账号模型 —— 云端 accounts 表的业务视图。
 * 纯类型文件：不引用资源、不含数据，保证可被测试目标直接编译。
 */
export interface Account {
  uid: string;
  phone: string;
  name: string;
  /** 注册时间文案「MM-DD HH:mm」 */
  createdAt: string;
}
