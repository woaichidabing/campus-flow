import { extractCategory, buildDemand, WantForm } from '../entry/src/main/ets/service/Extract';

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

// 品类识别（06 文档：词典规则，不调 AI）
ok(extractCategory('想买个联想笔记本') === '电子产品', 'laptop -> electronics');
ok(extractCategory('求购iPad平板上课用') === '电子产品', 'ipad alias -> electronics');
ok(extractCategory('高数教材第七版') === '学习用品', 'textbook -> study');
ok(extractCategory('纸质笔记本记笔记用') === '学习用品', 'paper notebook -> study');
ok(extractCategory('护眼台灯') === '生活用品', 'lamp -> life');
ok(extractCategory('木吉他一把') === '其他', 'guitar -> other');
ok(extractCategory('随便看看') === '', 'unknown -> empty');

function form(text: string, other: string, minText: string, maxText: string, condition: string): WantForm {
  return { text: text, other: other, minText: minText, maxText: maxText, condition: condition, campus: '北京大学' };
}

// 预算：上限输入优先，留空回退文本解析
ok(buildDemand(form('想买台灯', '', '', '300', '9成新'), 'D1').budget === 300, 'max input wins');
ok(buildDemand(form('预算1500左右想买平板', '', '', '', '不限'), 'D2').budget === 1500, 'fallback parseBudget');
ok(buildDemand(form('想买台灯', '', '', '', '不限'), 'D3').budget === null, 'no budget anywhere -> null');
// 下限与成色 chips 口径
ok(buildDemand(form('想买笔记本', '', '1000', '2000', '不限'), 'D4').budgetMin === 1000, 'min input kept');
ok(buildDemand(form('想买笔记本', '', '', '2000', '不限'), 'D5').condition === '', 'unlimited chip -> empty');
ok(buildDemand(form('想买笔记本', '', '', '2000', '95新'), 'D6').condition === '95新', 'chip kept');
// 其他要求并入需求文本参与关键词匹配；品类从合并文本识别
const d7 = buildDemand(form('想买个本子', '考研全书', '', '', '不限'), 'D7');
ok(d7.text.indexOf('考研全书') >= 0, 'other merged into text');
ok(d7.category === '学习用品', 'category from merged text');

console.log('EXTRACT TESTS PASSED · ' + n + ' assertions');