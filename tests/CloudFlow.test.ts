import {
  checkPhone,
  checkName,
  checkPassword,
  imageExtOf,
  checkImageBytes,
  toListing,
  toTrade,
  toDemand,
  toMessage,
  toAccount
} from '../entry/src/main/ets/service/CloudFlow';

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

// ---- 注册登录校验：返回空串表示通过，文案与云端规则一致

ok(checkPhone('') === '请填写手机号', '空手机号');
ok(checkPhone('   ') === '请填写手机号', '纯空格手机号');
ok(checkPhone('1380013800') === '手机格式无效', '10 位手机号');
ok(checkPhone('23800138000') === '手机格式无效', '非 1 开头');
ok(checkPhone('138001380001') === '手机格式无效', '12 位手机号');
ok(checkPhone('1380013800a') === '手机格式无效', '含字母');
ok(checkPhone('13800138000') === '', '合法手机号');
ok(checkPhone('  13800138000  ') === '', '前后空格裁掉');

ok(checkName('') === '请填写姓名', '空姓名');
ok(checkName('   ') === '请填写姓名', '纯空格姓名');
ok(checkName('一二三四五六七八九十') === '', '10 个字通过');
ok(checkName('一二三四五六七八九十甲') === '姓名不能超过 10 个字', '11 个字拒绝');

ok(checkPassword('') === '请填写密码', '空密码');
ok(checkPassword('12345') === '密码至少 6 位', '5 位密码');
ok(checkPassword('123456') === '', '6 位密码通过');

// ---- 商品解析

const rawListing = {
  id: 'L001',
  title: '联想笔记本',
  category: '电子产品',
  price: 1800,
  description: '成色很好',
  condition: '95新',
  campus: '北京大学',
  meetupLocation: '学生公寓3号楼',
  sellerId: 'U001',
  images: ['https://a.png', 'https://b.png'],
  createdAt: '2026-11-30 09:00',
  status: '在售',
  sold: true,
  sellerName: '校园小达人'
};
const l1 = toListing(rawListing);
ok(l1.id === 'L001', '商品 id');
ok(l1.title === '联想笔记本', '商品标题');
ok(l1.price === 1800, '商品价格');
ok(l1.meetupLocation === '学生公寓3号楼', '面交地点驼峰字段');
ok(l1.sellerId === 'U001', '卖家 id');
ok(l1.images.length === 2 && l1.images[0] === 'https://a.png', '图片数组');
ok(l1.sold === true, '已售标记');
ok(l1.sellerName === '校园小达人', '卖家昵称');

// 缺字段不崩：数值/字符串回落默认值
const l2 = toListing({ id: 'L9' });
ok(l2.id === 'L9', '只有 id 时保留 id');
ok(l2.title === '', '缺标题回落空串');
ok(l2.price === 0, '缺价格回落 0');
ok(l2.images.length === 0, '缺图片回落空数组');
ok(l2.sold === false, '缺已售标记回落 false');
ok(l2.sellerName === '', '缺卖家昵称回落空串');

// 类型不符：价格是字符串、images 不是数组
const l3 = toListing({ id: 'L8', price: '599', images: 'not-array' });
ok(l3.price === 599, '字符串价格转数字');
ok(l3.images.length === 0, 'images 非数组回落空');
ok(toListing({ id: 'L7', price: 'abc' }).price === 0, '非法价格回落 0');

// ---- 交易解析

const rawTrade = {
  id: 'T001',
  listingId: 'L001',
  title: '联想笔记本',
  price: 1800,
  status: '进行中',
  steps: [
    { label: '发布商品', time: '04-15 10:20', note: '', state: 'done' },
    { label: '交易进行中', time: '', note: '请按约定时间面交', state: 'current' }
  ],
  buyerId: 'U002',
  sellerId: 'U001'
};
const t1 = toTrade(rawTrade);
ok(t1.id === 'T001', '交易 id');
ok(t1.listingId === 'L001', '关联交易');
ok(t1.status === '进行中', '交易状态');
ok(t1.steps.length === 2, '时间线两步');
ok(t1.steps[1].note === '请按约定时间面交', '时间线副文案');
ok(t1.steps[1].state === 'current', '时间线状态');
ok(t1.buyerId === 'U002', '买家 id');
ok(t1.sellerId === 'U001', '卖家 id');
ok(toTrade({ id: 'T9' }).steps.length === 0, '缺时间线回落空数组');

// ---- 求购解析

const d1 = toDemand({
  id: 'D001',
  text: '想收一本高等数学',
  category: '书籍',
  budget: 30,
  budgetMin: 10,
  condition: '不限',
  campus: '北京大学',
  ownerId: 'U001',
  ownerName: '校园小达人',
  createdAt: '12-10 10:00'
});
ok(d1.id === 'D001', '求购 id');
ok(d1.budget === 30, '求购预算');
ok(d1.budgetMin === 10, '预算下限');
ok(d1.ownerId === 'U001', '求购发布者');
ok(d1.ownerName === '校园小达人', '求购发布者昵称');
ok(d1.createdAt === '12-10 10:00', '求购时间');

const d2 = toDemand({ id: 'D2', text: 'x', budget: null });
ok(d2.budget === null, '预算为 null 保持 null');
ok(d2.budgetMin === 0, '缺预算下限回落 0');
ok(d2.ownerId === '', '缺发布者回落空串');

// ---- 消息解析

const m1 = toMessage({
  id: 'M1',
  tradeId: 'T001',
  kind: 'created',
  title: '交易已发起',
  body: '联想笔记本 · ¥1800',
  time: '04-15 11:00',
  read: true
});
ok(m1.id === 'M1', '消息 id');
ok(m1.tradeId === 'T001', '消息关联交易');
ok(m1.kind === 'created', '消息类型');
ok(m1.read === true, '已读标记');
ok(toMessage({ id: 'M2' }).read === false, '缺已读标记回落未读');

// ---- 账号解析

const a1 = toAccount({ uid: 'U001', phone: '13800138000', name: '校园小达人', createdAt: '12-10 02:09' });
ok(a1.uid === 'U001', '账号 uid');
ok(a1.phone === '13800138000', '账号手机号');
ok(a1.name === '校园小达人', '账号姓名');
ok(a1.createdAt === '12-10 02:09', '账号注册时间');

// ---- 图片上传辅助：本地路径取扩展名 + 大小预检（与云端 2MB 规则同文案）

ok(imageExtOf('file:///data/storage/pub_1_0.jpg') === 'jpg', 'jpg 扩展名');
ok(imageExtOf('file:///data/a/b.PNG') === 'png', '大写扩展名转小写');
ok(imageExtOf('file:///data/a.jpeg') === 'jpeg', 'jpeg 保留');
ok(imageExtOf('file:///data/a.webp') === 'webp', 'webp 保留');
ok(imageExtOf('file:///data/a.heic') === 'jpg', '不支持的格式回落 jpg');
ok(imageExtOf('file:///data/noext') === 'jpg', '无扩展名回落 jpg');
ok(imageExtOf('') === 'jpg', '空串回落 jpg');
ok(imageExtOf('file:///data/a.jpg?x=1') === 'jpg', '带查询参数仍能取到');
ok(checkImageBytes(0) === '', '0 字节通过');
ok(checkImageBytes(2 * 1024 * 1024) === '', '正好 2MB 通过');
ok(checkImageBytes(2 * 1024 * 1024 + 1) === '图片不能超过 2MB', '超过 2MB 拒绝');

console.log('CLOUDFLOW TESTS PASSED · ' + n + ' assertions');
