import { appendImages, MAX_IMAGES, removeImageAt } from '../entry/src/main/ets/service/PublishFlow';

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

ok(MAX_IMAGES === 9, '最多 9 张（与发布页「最多9张」文案一致）');

// 追加：保序合并，返回新数组、不改入参
const base: string[] = ['a', 'b'];
const merged = appendImages(base, ['c'], 9);
ok(merged.join(',') === 'a,b,c', '按顺序追加');
ok(base.join(',') === 'a,b', '入参不被修改');

// 去重：同一张图重复选不重复占位
ok(appendImages(['a'], ['a', 'b'], 9).join(',') === 'a,b', '重复图片只保留一份');
ok(appendImages(['a', 'b'], ['b', 'a'], 9).join(',') === 'a,b', '已存在的图片不改变原位置');

// 上限：超出部分丢弃，总数不超过 max
ok(appendImages(['a', 'b'], ['c', 'd'], 3).join(',') === 'a,b,c', '超出上限的部分被丢弃');
ok(appendImages([], ['a', 'b', 'c'], 2).join(',') === 'a,b', '空起点也受上限约束');
ok(appendImages(['a'], [], 9).join(',') === 'a', '空追加保持原样');
ok(appendImages([], [], 9).length === 0, '全空返回空数组');

// 非法上限：max <= 0 时不保留任何图片
ok(appendImages(['a'], ['b'], 0).length === 0, '上限 0 返回空');
ok(appendImages(['a'], ['b'], -1).length === 0, '负上限返回空');

// 忽略空串（选图失败或取消时的兜底）
ok(appendImages(['a'], ['', 'b'], 9).join(',') === 'a,b', '空串被忽略');

// 移除指定位置：越界时原样返回
const cur: string[] = ['a', 'b', 'c'];
ok(removeImageAt(cur, 1).join(',') === 'a,c', '移除中间一张');
ok(removeImageAt(cur, 0).join(',') === 'b,c', '移除第一张');
ok(removeImageAt(cur, 2).join(',') === 'a,b', '移除最后一张');
ok(removeImageAt(cur, 3).join(',') === 'a,b,c', '越界下标不改动');
ok(removeImageAt(cur, -1).join(',') === 'a,b,c', '负下标不改动');
ok(cur.join(',') === 'a,b,c', '入参不被修改');

console.log('PUBLISHFLOW TESTS PASSED · ' + n + ' assertions');
