// 匹配评估运行器：三选手（简单条件筛选 / 关键词规则 / 完整评分）同场考 20 需求×40 商品。
// 指标：P@3、R@5、覆盖率、top1 命中、理由正确性（仅完整评分产生理由）。
import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';

const require = createRequire(import.meta.url);
const ts = require('D:/devecostudio-windows-26.0.0.851/DevEco Studio/sdk/default/openharmony/ets/build-tools/ets-loader/node_modules/typescript/lib/typescript.js');
const root = 'F:/campus-flow/app';
const out = path.join(root, '.tmp-eval');
fs.rmSync(out, { recursive: true, force: true });

const files = [
  ['entry/src/main/ets/model/Listing.ets', 'model/Listing.js'],
  ['entry/src/main/ets/model/Demand.ets', 'model/Demand.js'],
  ['entry/src/main/ets/service/Match.ets', 'service/Match.js']
];
for (const [src, dest] of files) {
  const code = fs.readFileSync(path.join(root, src), 'utf8');
  const js = ts.transpileModule(code, { compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 } }).outputText;
  const dp = path.join(out, dest);
  fs.mkdirSync(path.dirname(dp), { recursive: true });
  fs.writeFileSync(dp, js);
}
const { match, tokensOf, budgetValid } = require(path.join(out, 'service/Match.js'));

const data = JSON.parse(fs.readFileSync(path.join(root, 'scripts/eval-data.json'), 'utf8'));
const items = data.items.map((x) => Object.assign({}, x, { images: [], meetupLocation: '', sellerId: 'U001' }));
const byId = new Map(items.map((x) => [x.id, x]));

function candidates(d) {
  return items.filter((x) => x.status === '在售'
    && (d.category === '' || x.category === d.category)
    && (!budgetValid(d.budget) || x.price <= d.budget));
}
function overlap(d, x) {
  const dt = tokensOf(d.text);
  if (dt.length === 0) return 1;
  const it = tokensOf(x.title + ' ' + x.description);
  return dt.filter((t) => it.includes(t)).length / dt.length;
}
function baseRun(d) {
  return candidates(d).sort((a, b) => a.price - b.price).map((x) => ({ itemId: x.id, score: 0, reasons: [] }));
}
function kwRun(d) {
  return candidates(d).sort((a, b) => overlap(d, b) - overlap(d, a) || a.price - b.price).map((x) => ({ itemId: x.id, score: 0, reasons: [] }));
}
function fullRun(d) { return match(d, items); }

function metrics(run) {
  let p3 = 0, r5 = 0, top1 = 0, cov = 0;
  const per = [];
  for (const d of data.demands) {
    const res = run(d);
    const truth = data.truth[d.id];
    const t3 = res.slice(0, 3).map((r) => r.itemId);
    const t5 = res.slice(0, 5).map((r) => r.itemId);
    const hit3 = t3.filter((id) => truth.includes(id)).length;
    const hit5 = t5.filter((id) => truth.includes(id)).length;
    const pp = res.length === 0 ? 0 : hit3 / Math.min(3, res.length);
    const rr = hit5 / truth.length;
    p3 += pp; r5 += rr; top1 += res.length > 0 && truth.includes(res[0].itemId) ? 1 : 0; cov += res.length > 0 ? 1 : 0;
    per.push({ d: d.id, n: res.length, top3: t3, p3: pp, r5: rr });
  }
  const n = data.demands.length;
  return { P3: p3 / n, R5: r5 / n, top1: top1 / n, coverage: cov / n, per };
}

function reasonViolations() {
  const bad = [];
  for (const d of data.demands) {
    for (const r of match(d, items)) {
      const x = byId.get(r.itemId);
      for (const reason of r.reasons) {
        let ok = true;
        if (reason.startsWith('商品类别一致')) ok = reason.includes(x.category);
        else if (reason.startsWith('价格符合预算')) ok = reason.includes('¥' + x.price) && reason.includes('¥' + d.budget);
        else if (reason.startsWith('未设预算')) ok = !budgetValid(d.budget);
        else if (reason.startsWith('成色')) ok = reason.includes(x.condition);
        else if (reason.startsWith('未作成色要求')) ok = d.condition === '';
        else if (reason.startsWith('同校区')) ok = x.campus === d.campus;
        else if (reason.startsWith('跨校区')) ok = reason.includes(x.campus) && x.campus !== d.campus;
        else if (reason.startsWith('未指定校区')) ok = d.campus === '';
        else if (reason.startsWith('标题/描述命中')) {
          const words = reason.split('『')[1].split('』')[0].split('、');
          const it = tokensOf(x.title + ' ' + x.description);
          ok = words.every((w) => it.includes(w));
        } else if (reason.startsWith('未命中需求关键词')) ok = overlap(d, x) === 0;
        else if (reason.startsWith('未提取到关键词')) ok = tokensOf(d.text).length === 0;
        if (!ok) bad.push({ d: d.id, item: r.itemId, reason });
      }
    }
  }
  return bad;
}

const runs = { baseline: metrics(baseRun), keyword: metrics(kwRun), full: metrics(fullRun) };
const bad = reasonViolations();
console.log('contestant\tP@3\tR@5\ttop1\tcoverage');
for (const k of Object.keys(runs)) {
  const m = runs[k];
  console.log(k + '\t' + m.P3.toFixed(3) + '\t' + m.R5.toFixed(3) + '\t' + m.top1.toFixed(3) + '\t' + m.coverage.toFixed(3));
}
console.log('reasonViolations=' + bad.length);
if (bad.length > 0) console.log(JSON.stringify(bad.slice(0, 10)));
console.log('--- per-demand (full) ---');
for (const p of runs.full.per) {
  console.log(p.d + '\tn=' + p.n + '\tP@3=' + p.p3.toFixed(2) + '\tR@5=' + p.r5.toFixed(2) + '\ttop3=' + p.top3.join(','));
}
fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify({ runs: { baseline: { P3: runs.baseline.P3, R5: runs.baseline.R5, top1: runs.baseline.top1, coverage: runs.baseline.coverage }, keyword: { P3: runs.keyword.P3, R5: runs.keyword.R5, top1: runs.keyword.top1, coverage: runs.keyword.coverage }, full: { P3: runs.full.P3, R5: runs.full.R5, top1: runs.full.top1, coverage: runs.full.coverage } }, reasonViolations: bad.length, per: runs.full.per }, null, 2));
console.log('SUMMARY WRITTEN');