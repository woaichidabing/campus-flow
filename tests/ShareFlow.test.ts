import { shareText } from '../entry/src/main/ets/service/ShareFlow';

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

// 完整三段：标题 + 价格 + 面交地点（复制到剪贴板的口径）
ok(shareText('索尼耳机', 599, '图书馆门口') === '【校园闲置】索尼耳机 ¥599 · 图书馆门口面交', '完整文案');

// 无地点：只留标题与价格，末尾不留分隔符
ok(shareText('索尼耳机', 599, '') === '【校园闲置】索尼耳机 ¥599', '无地点不加地点段');

// 价格无效（0 / 负数 / NaN）：不显示价格段
ok(shareText('索尼耳机', 0, '图书馆门口') === '【校园闲置】索尼耳机 · 图书馆门口面交', '价格为 0 不显示');
ok(shareText('索尼耳机', -5, '') === '【校园闲置】索尼耳机', '负价格不显示');
ok(shareText('索尼耳机', NaN, '') === '【校园闲置】索尼耳机', 'NaN 价格不显示');

// 标题为空：回落占位名，避免文案以「】」开头
ok(shareText('', 599, '') === '【校园闲置】闲置好物 ¥599', '空标题回落占位');
ok(shareText('   ', 599, '') === '【校园闲置】闲置好物 ¥599', '纯空格标题回落占位');

// 标题前后空格需裁掉
ok(shareText('  台灯  ', 89, '  学生公寓3号楼  ') === '【校园闲置】台灯 ¥89 · 学生公寓3号楼面交', '标题与地点裁空格');

// 整数价格不带小数
ok(shareText('台灯', 89.5, '') === '【校园闲置】台灯 ¥89.5', '小数价格原样保留');

console.log('SHAREFLOW TESTS PASSED · ' + n + ' assertions');
