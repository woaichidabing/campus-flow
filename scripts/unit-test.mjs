// 宿主侧单元测试运行器：把纯逻辑 .ets 用 SDK 自带 TypeScript  transpile 后在 node 跑断言。
// 只测 service/model 纯逻辑接缝；UI 验证走模拟器截图。
import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';

const require = createRequire(import.meta.url);
const ts = require('D:/devecostudio-windows-26.0.0.851/DevEco Studio/sdk/default/openharmony/ets/build-tools/ets-loader/node_modules/typescript/lib/typescript.js');

const root = 'F:/campus-flow/app';
const out = path.join(root, '.tmp-unit');
fs.rmSync(out, { recursive: true, force: true });

const files = [
  ['entry/src/main/ets/model/Listing.ets', 'model/Listing.js'],
  ['entry/src/main/ets/service/LocalStore.ets', 'service/LocalStore.js'],
  ['entry/src/main/ets/service/Query.ets', 'service/Query.js'],
  ['entry/src/main/ets/service/Match.ets', 'service/Match.js'],
  ['entry/src/main/ets/service/Extract.ets', 'service/Extract.js'],
  ['entry/src/main/ets/model/Demand.ets', 'model/Demand.js'],
  ['entry/src/main/ets/model/Trade.ets', 'model/Trade.js'],
  ['entry/src/main/ets/model/Message.ets', 'model/Message.js'],
  ['entry/src/main/ets/service/TradeFlow.ets', 'service/TradeFlow.js'],
  ['entry/src/main/ets/service/MessageFlow.ets', 'service/MessageFlow.js'],
  ['entry/src/main/ets/service/Bootstrap.ets', 'service/Bootstrap.js'],
  ['entry/src/main/ets/data/Categories.ets', 'data/Categories.js'],
  ['entry/src/main/ets/data/Campus.ets', 'data/Campus.js'],
  ['entry/src/main/ets/service/CampusFlow.ets', 'service/CampusFlow.js'],
  ['entry/src/main/ets/service/ShareFlow.ets', 'service/ShareFlow.js'],
  ['entry/src/main/ets/service/PublishFlow.ets', 'service/PublishFlow.js'],
  ['entry/src/main/ets/service/Stats.ets', 'service/Stats.js'],
  ['entry/src/main/ets/model/Account.ets', 'model/Account.js'],
  ['entry/src/main/ets/service/CloudFlow.ets', 'service/CloudFlow.js'],
  ['entry/src/main/ets/service/Session.ets', 'service/Session.js'],
  ['tests/LocalStore.test.ts', 'tests/LocalStore.test.js'],
  ['tests/Query.test.ts', 'tests/Query.test.js'],
  ['tests/TradeFlow.test.ts', 'tests/TradeFlow.test.js'],
  ['tests/MessageFlow.test.ts', 'tests/MessageFlow.test.js'],
  ['tests/Bootstrap.test.ts', 'tests/Bootstrap.test.js'],
  ['tests/CampusFlow.test.ts', 'tests/CampusFlow.test.js'],
  ['tests/ShareFlow.test.ts', 'tests/ShareFlow.test.js'],
  ['tests/PublishFlow.test.ts', 'tests/PublishFlow.test.js'],
  ['tests/Stats.test.ts', 'tests/Stats.test.js'],
  ['tests/Match.test.ts', 'tests/Match.test.js'],
  ['tests/Extract.test.ts', 'tests/Extract.test.js'],
  ['tests/CloudFlow.test.ts', 'tests/CloudFlow.test.js'],
  ['tests/Session.test.ts', 'tests/Session.test.js'],
  ['tests/LocalStoreReplace.test.ts', 'tests/LocalStoreReplace.test.js']
];

for (const [src, dest] of files) {
  let code = fs.readFileSync(path.join(root, src), 'utf8');
  if (src.startsWith('tests/')) {
    code = code
      .replace('../entry/src/main/ets/service/LocalStore', '../service/LocalStore')
      .replace('../entry/src/main/ets/service/Query', '../service/Query')
      .replace('../entry/src/main/ets/service/Match', '../service/Match')
      .replace('../entry/src/main/ets/service/Extract', '../service/Extract')
      .replace('../entry/src/main/ets/model/Demand', '../model/Demand')
      .replace('../entry/src/main/ets/model/Listing', '../model/Listing')
      .replace('../entry/src/main/ets/model/Trade', '../model/Trade')
      .replace('../entry/src/main/ets/model/Message', '../model/Message')
      .replace('../entry/src/main/ets/service/TradeFlow', '../service/TradeFlow')
      .replace('../entry/src/main/ets/service/MessageFlow', '../service/MessageFlow')
      .replace('../entry/src/main/ets/service/Bootstrap', '../service/Bootstrap')
      .replace('../entry/src/main/ets/service/CampusFlow', '../service/CampusFlow')
      .replace('../entry/src/main/ets/service/ShareFlow', '../service/ShareFlow')
      .replace('../entry/src/main/ets/service/PublishFlow', '../service/PublishFlow')
      .replace('../entry/src/main/ets/service/Stats', '../service/Stats')
      .replace('../entry/src/main/ets/data/Campus', '../data/Campus')
      .replace('../entry/src/main/ets/data/Categories', '../data/Categories')
      .replace('../entry/src/main/ets/model/Account', '../model/Account')
      .replace('../entry/src/main/ets/service/CloudFlow', '../service/CloudFlow')
      .replace('../entry/src/main/ets/service/Session', '../service/Session');
  }
  const js = ts.transpileModule(code, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
  }).outputText;
  const dp = path.join(out, dest);
  fs.mkdirSync(path.dirname(dp), { recursive: true });
  fs.writeFileSync(dp, js);
}

require(path.join(out, 'tests/LocalStore.test.js'));
require(path.join(out, 'tests/Query.test.js'));
require(path.join(out, 'tests/TradeFlow.test.js'));
require(path.join(out, 'tests/MessageFlow.test.js'));
require(path.join(out, 'tests/Bootstrap.test.js'));
require(path.join(out, 'tests/CampusFlow.test.js'));
require(path.join(out, 'tests/ShareFlow.test.js'));
require(path.join(out, 'tests/PublishFlow.test.js'));
require(path.join(out, 'tests/Stats.test.js'));
require(path.join(out, 'tests/Match.test.js'));
require(path.join(out, 'tests/Extract.test.js'));
require(path.join(out, 'tests/CloudFlow.test.js'));
require(path.join(out, 'tests/Session.test.js'));
require(path.join(out, 'tests/LocalStoreReplace.test.js'));