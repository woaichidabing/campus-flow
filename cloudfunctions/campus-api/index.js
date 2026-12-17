'use strict';

/**
 * 校园闲置资源智能流转平台 —— 云端接口（CloudBase HTTP 事件函数）
 *
 * 请求：POST { action: 'auth.login', data: {...} }，登录后带 Authorization: Bearer <token>
 * 响应：{ ok: true, data } 或 { ok: false, error, code }
 *
 * 数据表（PostgreSQL，前缀 cf_ 避免与其他项目冲突）：
 *   cf_accounts / cf_sessions / cf_listings / cf_demands / cf_trades / cf_favorites / cf_messages
 * 账号密码在云端加盐 scrypt 哈希，不存明文；手机号唯一；登录态用会话表 + 30 天有效期。
 */

const tcb = require('@cloudbase/node-sdk');
const crypto = require('crypto');

const app = tcb.init({ env: tcb.SYMBOL_DEFAULT_ENV });
const db = app.rdb();

const T = {
  accounts: 'cf_accounts',
  sessions: 'cf_sessions',
  listings: 'cf_listings',
  demands: 'cf_demands',
  trades: 'cf_trades',
  favorites: 'cf_favorites',
  messages: 'cf_messages'
};

const TRADE_ONGOING = '进行中';
const TRADE_DONE = '已完成';
const STEP_DONE = 'done';
const STEP_CURRENT = 'current';
const STEP_TODO = 'todo';
const MEETUP_NOTE = '请按约定时间面交';
const BOOK_PREFIX = '已预约面交：';
const MSG_CREATED = 'created';
const MSG_BOOKED = 'booked';
const MSG_DONE = 'done';
const SESSION_DAYS = 30;

// ---------------------------------------------------------------- 工具

function pad2(v) {
  return v < 10 ? '0' + v : String(v);
}

/** 时间文案「MM-DD HH:mm」，与 App 端 formatTradeTime 对齐。 */
function nowText(d) {
  const t = d || new Date();
  return pad2(t.getMonth() + 1) + '-' + pad2(t.getDate()) + ' ' + pad2(t.getHours()) + ':' + pad2(t.getMinutes());
}

function ok(data) {
  return { ok: true, data: data === undefined ? null : data };
}

function fail(error, code) {
  return { ok: false, error: error, code: code || 'ERROR' };
}

class ApiError extends Error {
  constructor(message, code) {
    super(message);
    this.code = code || 'ERROR';
  }
}

function hashPassword(plain) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.scryptSync(plain, salt, 64).toString('hex');
  return salt + ':' + hash;
}

function verifyPassword(plain, stored) {
  if (typeof stored !== 'string' || stored.indexOf(':') < 0) {
    return false;
  }
  const parts = stored.split(':');
  const mine = crypto.scryptSync(plain, parts[0], 64).toString('hex');
  const a = Buffer.from(mine, 'hex');
  const b = Buffer.from(parts[1], 'hex');
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

function newToken() {
  return crypto.randomBytes(24).toString('hex');
}

function newId(prefix) {
  return prefix + Date.now().toString() + '_' + crypto.randomBytes(3).toString('hex');
}

const PHONE_RE = /^1\d{10}$/;

function checkPhone(phone) {
  const p = String(phone || '').trim();
  if (p.length === 0) {
    throw new ApiError('请填写手机号', 'PHONE_EMPTY');
  }
  if (!PHONE_RE.test(p)) {
    throw new ApiError('手机格式无效', 'PHONE_INVALID');
  }
  return p;
}

function checkName(name) {
  const n = String(name || '').trim();
  if (n.length === 0) {
    throw new ApiError('请填写姓名', 'NAME_EMPTY');
  }
  if (n.length > 10) {
    throw new ApiError('姓名不能超过 10 个字', 'NAME_TOO_LONG');
  }
  return n;
}

function checkPassword(password) {
  const p = String(password || '');
  if (p.length === 0) {
    throw new ApiError('请填写密码', 'PASSWORD_EMPTY');
  }
  if (p.length < 6) {
    throw new ApiError('密码至少 6 位', 'PASSWORD_TOO_SHORT');
  }
  return p;
}

/** jsonb 列读出来可能是数组/对象/字符串，统一成数组。 */
function parseJsonArray(value) {
  if (Array.isArray(value)) {
    return value;
  }
  if (typeof value === 'string') {
    try {
      const v = JSON.parse(value);
      return Array.isArray(v) ? v : [];
    } catch (err) {
      return [];
    }
  }
  return [];
}

function parseJsonObject(value) {
  if (value && typeof value === 'object' && !Array.isArray(value)) {
    return value;
  }
  if (typeof value === 'string') {
    try {
      const v = JSON.parse(value);
      return v && typeof v === 'object' ? v : null;
    } catch (err) {
      return null;
    }
  }
  return null;
}

/** 解析 HTTP 网关 / 直接调用两种入参。 */
function parseRequest(event) {
  let e = event;
  if (typeof e === 'string') {
    try {
      e = JSON.parse(e);
    } catch (err) {
      e = {};
    }
  }
  if (e && e.body !== undefined) {
    let body = e.body;
    if (e.isBase64Encoded && typeof body === 'string') {
      body = Buffer.from(body, 'base64').toString('utf8');
    }
    if (typeof body === 'string') {
      try {
        body = JSON.parse(body);
      } catch (err) {
        body = {};
      }
    }
    return { headers: e.headers || {}, body: body || {} };
  }
  return { headers: (e && e.headers) || {}, body: e || {} };
}

function reply(result) {
  return {
    statusCode: 200,
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
    body: JSON.stringify(result)
  };
}

function bearerToken(headers) {
  const raw = headers.authorization || headers.Authorization || '';
  const m = /^Bearer\s+(.+)$/i.exec(String(raw).trim());
  return m ? m[1].trim() : '';
}

// ---------------------------------------------------------------- 查询辅助

function rowsOf(res, what) {
  if (res && res.error) {
    throw new ApiError('数据库错误（' + what + '）', 'DB_ERROR');
  }
  return res && Array.isArray(res.data) ? res.data : [];
}

function firstOf(res, what) {
  const list = rowsOf(res, what);
  return list.length > 0 ? list[0] : null;
}

async function mustInsert(table, row, what) {
  const res = await db.from(table).insert(row);
  if (res && res.error) {
    throw new ApiError('写入失败（' + what + '）', 'DB_ERROR');
  }
  return res;
}

async function mustUpdate(table, patch, filters, what) {
  let q = db.from(table).update(patch);
  for (const f of filters) {
    q = q.eq(f[0], f[1]);
  }
  const res = await q;
  if (res && res.error) {
    throw new ApiError('更新失败（' + what + '）', 'DB_ERROR');
  }
  return res;
}

async function mustDelete(table, filters, what) {
  let q = db.from(table).delete();
  for (const f of filters) {
    q = q.eq(f[0], f[1]);
  }
  const res = await q;
  if (res && res.error) {
    throw new ApiError('删除失败（' + what + '）', 'DB_ERROR');
  }
  return res;
}

/** in 查询；接口不支持时回退为逐个 eq 查询。 */
async function selectIn(table, col, values, what) {
  if (!values || values.length === 0) {
    return [];
  }
  try {
    const res = await db.from(table).select('*').in(col, values).limit(1000);
    if (res && res.error) {
      throw new Error('in unsupported');
    }
    return Array.isArray(res.data) ? res.data : [];
  } catch (err) {
    const out = [];
    for (const v of values) {
      const r = await db.from(table).select('*').eq(col, v).limit(1000);
      if (r && !r.error && Array.isArray(r.data)) {
        for (const row of r.data) {
          out.push(row);
        }
      }
    }
    return out;
  }
}

// ---------------------------------------------------------------- 行 → 业务对象

function toAccount(row) {
  return { uid: row.uid, phone: row.phone, name: row.name, createdAt: row.created_at };
}

function toListing(row) {
  return {
    id: row.id,
    title: row.title,
    category: row.category,
    price: Number(row.price || 0),
    description: row.description,
    condition: row.condition,
    campus: row.campus,
    meetupLocation: row.meetup_location,
    sellerId: row.seller_id,
    images: parseJsonArray(row.images),
    createdAt: row.created_at,
    status: row.status
  };
}

function toDemand(row) {
  return {
    id: row.id,
    text: row.text,
    category: row.category,
    budget: row.budget === null || row.budget === undefined ? null : Number(row.budget),
    budgetMin: Number(row.budget_min || 0),
    condition: row.condition,
    campus: row.campus,
    ownerId: row.owner_id,
    createdAt: row.created_at
  };
}

function toTrade(row) {
  return {
    id: row.id,
    listingId: row.listing_id,
    title: row.title,
    price: Number(row.price || 0),
    status: row.status,
    steps: parseJsonArray(row.steps),
    buyerId: row.buyer_id,
    sellerId: row.seller_id
  };
}

function toMessage(row, uid) {
  const readBy = parseJsonArray(row.read_by);
  return {
    id: row.id,
    tradeId: row.trade_id,
    kind: row.kind,
    title: row.title,
    body: row.body,
    time: row.time,
    read: readBy.indexOf(uid) >= 0
  };
}

// ---------------------------------------------------------------- 播种

const SEED_ACCOUNTS = [
  { uid: 'U001', phone: '13800138000', name: '校园小达人', password: '123456' },
  { uid: 'U002', phone: '13900139000', name: '耳机发烧友', password: '123456' }
];

const SEED_LISTINGS = [
  {
    id: 'L001',
    title: '联想笔记本',
    category: '电子产品',
    price: 1800,
    description: '使用不到一年，成色很好，支持面交。',
    condition: '95新',
    campus: '北京大学',
    meetup_location: '学生公寓3号楼',
    seller_id: 'U001',
    images: [],
    created_at: '2026-11-30 09:00',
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
    meetup_location: '图书馆门口',
    seller_id: 'U002',
    images: [],
    created_at: '2026-11-30 10:30',
    status: '在售'
  }
];

function seedTradeRow(id, listingId, title, price, buyerId, sellerId, status, times) {
  const done = status === TRADE_DONE;
  return {
    id: id,
    listing_id: listingId,
    title: title,
    price: price,
    status: status,
    buyer_id: buyerId,
    seller_id: sellerId,
    created_at: times[0],
    steps: [
      { label: '发布商品', time: times[0], note: '', state: STEP_DONE },
      { label: '买家已联系', time: times[1], note: '', state: STEP_DONE },
      { label: '交易进行中', time: times[2], note: times[2].length > 0 ? '' : MEETUP_NOTE, state: done ? STEP_DONE : STEP_CURRENT },
      { label: '交易完成', time: times[3], note: '', state: done ? STEP_DONE : STEP_TODO }
    ]
  };
}

const SEED_TRADES = [
  seedTradeRow('T001', 'L001', '联想笔记本', 1800, 'U002', 'U001', TRADE_ONGOING, ['04-15 10:20', '04-15 11:00', '', '']),
  seedTradeRow('T002', 'L002', '索尼耳机', 599, 'U001', 'U002', TRADE_DONE, ['04-12 09:30', '04-12 10:15', '04-12 14:00', '04-12 18:20'])
];

const SEED_MESSAGES = [
  { id: 'MT002', trade_id: 'T002', kind: MSG_DONE, title: '交易已完成', body: '索尼耳机 · ¥599，感谢使用校园流转', time: '04-12 18:20', read_by: ['U001', 'U002'] },
  { id: 'MT001', trade_id: 'T001', kind: MSG_CREATED, title: '交易已发起', body: '联想笔记本 · ¥1800，买家已联系你', time: '04-15 11:00', read_by: ['U001', 'U002'] }
];

let seeded = false;

/** 幂等播种：演示账号不存在时一并写入种子商品、交易与消息。 */
async function ensureSeeded() {
  if (seeded) {
    return;
  }
  const exists = firstOf(await db.from(T.accounts).select('uid').eq('uid', 'U001').limit(1), '播种检查');
  if (exists) {
    seeded = true;
    return;
  }
  const now = nowText();
  for (const a of SEED_ACCOUNTS) {
    await mustInsert(T.accounts, {
      uid: a.uid,
      phone: a.phone,
      name: a.name,
      password_hash: hashPassword(a.password),
      created_at: now
    }, '播种账号');
  }
  for (const l of SEED_LISTINGS) {
    await mustInsert(T.listings, l, '播种商品');
  }
  for (const t of SEED_TRADES) {
    await mustInsert(T.trades, t, '播种交易');
  }
  for (const m of SEED_MESSAGES) {
    await mustInsert(T.messages, m, '播种消息');
  }
  seeded = true;
}

// ---------------------------------------------------------------- 鉴权

async function requireAuth(headers) {
  const token = bearerToken(headers);
  if (token.length === 0) {
    throw new ApiError('请先登录', 'UNAUTHORIZED');
  }
  const session = firstOf(await db.from(T.sessions).select('*').eq('token', token).limit(1), '会话');
  if (!session) {
    throw new ApiError('登录已失效，请重新登录', 'TOKEN_INVALID');
  }
  if (new Date(session.expires_at).getTime() < Date.now()) {
    await mustDelete(T.sessions, [['token', token]], '清理过期会话');
    throw new ApiError('登录已过期，请重新登录', 'TOKEN_EXPIRED');
  }
  const account = firstOf(await db.from(T.accounts).select('*').eq('uid', session.uid).limit(1), '账号');
  if (!account) {
    throw new ApiError('账号不存在', 'ACCOUNT_NOT_FOUND');
  }
  return { uid: account.uid, account: account, token: token };
}

async function createSession(uid) {
  const token = newToken();
  const expires = new Date(Date.now() + SESSION_DAYS * 24 * 3600 * 1000).toISOString();
  await mustInsert(T.sessions, { token: token, uid: uid, expires_at: expires }, '创建会话');
  return token;
}

async function nextUid() {
  const list = rowsOf(await db.from(T.accounts).select('uid').limit(1000), '账号列表');
  let max = 0;
  for (const a of list) {
    const m = /^U(\d+)$/.exec(String(a.uid || ''));
    if (m) {
      const n = parseInt(m[1], 10);
      if (n > max) {
        max = n;
      }
    }
  }
  return 'U' + String(max + 1).padStart(3, '0');
}

// ---------------------------------------------------------------- 账号

async function register(data) {
  const phone = checkPhone(data.phone);
  const name = checkName(data.name);
  const password = checkPassword(data.password);

  const dup = firstOf(await db.from(T.accounts).select('uid').eq('phone', phone).limit(1), '查重');
  if (dup) {
    throw new ApiError('该手机号已注册，去登录', 'PHONE_TAKEN');
  }
  const uid = await nextUid();
  const createdAt = nowText();
  await mustInsert(T.accounts, {
    uid: uid,
    phone: phone,
    name: name,
    password_hash: hashPassword(password),
    created_at: createdAt
  }, '注册账号');
  await mustInsert(T.favorites, { uid: uid, listing_ids: [] }, '初始化收藏');
  const token = await createSession(uid);
  return ok({ token: token, account: { uid: uid, phone: phone, name: name, createdAt: createdAt } });
}

async function login(data) {
  const phone = checkPhone(data.phone);
  const password = String(data.password || '');
  if (password.length === 0) {
    throw new ApiError('请填写密码', 'PASSWORD_EMPTY');
  }
  const account = firstOf(await db.from(T.accounts).select('*').eq('phone', phone).limit(1), '登录查询');
  if (!account) {
    throw new ApiError('该手机号未注册', 'ACCOUNT_NOT_FOUND');
  }
  if (!verifyPassword(password, account.password_hash)) {
    throw new ApiError('密码不正确', 'PASSWORD_WRONG');
  }
  const token = await createSession(account.uid);
  return ok({ token: token, account: toAccount(account) });
}

async function logout(ctx) {
  await mustDelete(T.sessions, [['token', ctx.token]], '登出');
  return ok(null);
}

async function me(ctx) {
  return ok({ account: toAccount(ctx.account) });
}

/** 注销账号：删账号本身 + 它发布的商品与求购 + 它参与的交易及消息 + 它的收藏与会话。 */
async function deleteAccount(ctx) {
  const uid = ctx.uid;
  const trades = await myTrades(uid);
  const tradeIds = trades.map(function (t) {
    return t.id;
  });
  for (const id of tradeIds) {
    await mustDelete(T.messages, [['trade_id', id]], '删除交易消息');
  }
  await mustDelete(T.trades, [['buyer_id', uid]], '删除我买的交易');
  await mustDelete(T.trades, [['seller_id', uid]], '删除我卖的交易');
  await mustDelete(T.listings, [['seller_id', uid]], '删除我的商品');
  await mustDelete(T.demands, [['owner_id', uid]], '删除我的求购');
  await mustDelete(T.favorites, [['uid', uid]], '删除我的收藏');
  await mustDelete(T.sessions, [['uid', uid]], '删除我的会话');
  await mustDelete(T.accounts, [['uid', uid]], '注销账号');
  return ok(null);
}

/** 清除当前账号数据：删它发布的商品与求购、它参与的交易及消息、它的收藏；账号与会话保留。 */
async function clearAccountData(ctx) {
  const uid = ctx.uid;
  const trades = await myTrades(uid);
  const tradeIds = trades.map(function (t) {
    return t.id;
  });
  for (const id of tradeIds) {
    await mustDelete(T.messages, [['trade_id', id]], '删除交易消息');
  }
  await mustDelete(T.trades, [['buyer_id', uid]], '删除我买的交易');
  await mustDelete(T.trades, [['seller_id', uid]], '删除我卖的交易');
  await mustDelete(T.listings, [['seller_id', uid]], '删除我的商品');
  await mustDelete(T.demands, [['owner_id', uid]], '删除我的求购');
  await mustDelete(T.favorites, [['uid', uid]], '删除我的收藏');
  return ok(null);
}

// ---------------------------------------------------------------- 商品

async function soldListingIds() {
  const list = rowsOf(await db.from(T.trades).select('listing_id').eq('status', TRADE_DONE).limit(1000), '已售商品');
  const ids = [];
  for (const t of list) {
    if (ids.indexOf(t.listing_id) < 0) {
      ids.push(t.listing_id);
    }
  }
  return ids;
}

async function sellerNames() {
  const list = rowsOf(await db.from(T.accounts).select('uid,name').limit(1000), '卖家昵称');
  const map = {};
  for (const a of list) {
    map[a.uid] = a.name;
  }
  return map;
}

/** 云存储 fileID 换成可访问的临时链接；非云存储路径原样返回。 */
async function withImageUrls(items) {
  const ids = [];
  for (const it of items) {
    for (const img of it.images || []) {
      if (typeof img === 'string' && img.indexOf('cloud://') === 0 && ids.indexOf(img) < 0) {
        ids.push(img);
      }
    }
  }
  if (ids.length === 0) {
    return items;
  }
  let map = {};
  try {
    const res = await app.getTempFileURL({ fileList: ids });
    for (const f of res.fileList || []) {
      map[f.fileID] = f.tempFileURL;
    }
  } catch (err) {
    map = {};
  }
  return items.map(function (it) {
    const imgs = (it.images || []).map(function (img) {
      return map[img] || img;
    });
    return Object.assign({}, it, { images: imgs });
  });
}

async function decorateListings(items) {
  const sold = await soldListingIds();
  const names = await sellerNames();
  const withUrls = await withImageUrls(items);
  return withUrls.map(function (it) {
    return Object.assign({}, it, {
      sold: sold.indexOf(it.id) >= 0,
      sellerName: names[it.sellerId] || '校园用户'
    });
  });
}

async function listListings() {
  const list = rowsOf(await db.from(T.listings).select('*').order('created_at', { ascending: true }).limit(1000), '商品列表');
  const items = list.map(toListing);
  return ok({ items: await decorateListings(items) });
}

async function listingDetail(data) {
  const id = String(data.id || '');
  const row = firstOf(await db.from(T.listings).select('*').eq('id', id).limit(1), '商品详情');
  if (!row) {
    throw new ApiError('商品不存在', 'NOT_FOUND');
  }
  const decorated = await decorateListings([toListing(row)]);
  return ok({ item: decorated[0] });
}

async function publishListing(ctx, data) {
  const title = String(data.title || '').trim();
  if (title.length === 0) {
    throw new ApiError('请填写商品标题', 'TITLE_EMPTY');
  }
  const price = Number(data.price);
  if (!isFinite(price) || price <= 0) {
    throw new ApiError('请填写有效价格', 'PRICE_INVALID');
  }
  const row = {
    id: newId('L'),
    title: title,
    category: String(data.category || '其他'),
    price: price,
    description: String(data.description || ''),
    condition: String(data.condition || '全新'),
    campus: String(data.campus || '北京大学'),
    meetup_location: String(data.meetupLocation || '图书馆门口'),
    seller_id: ctx.uid,
    images: Array.isArray(data.images) ? data.images.slice(0, 9) : [],
    created_at: nowText(),
    status: '在售'
  };
  await mustInsert(T.listings, row, '发布商品');
  const decorated = await decorateListings([toListing(row)]);
  return ok({ item: decorated[0] });
}

// ---------------------------------------------------------------- 求购

async function listDemands() {
  const list = rowsOf(await db.from(T.demands).select('*').order('created_at', { ascending: true }).limit(1000), '求购列表');
  const names = await sellerNames();
  const items = list.map(toDemand).map(function (d) {
    return Object.assign({}, d, { ownerName: names[d.ownerId] || '校园用户' });
  });
  return ok({ items: items });
}

async function publishDemand(ctx, data) {
  const text = String(data.text || '').trim();
  if (text.length === 0) {
    throw new ApiError('请填写想买的商品', 'TEXT_EMPTY');
  }
  const row = {
    id: newId('D'),
    text: text,
    category: String(data.category || '未识别'),
    budget: data.budget === null || data.budget === undefined || data.budget === '' ? null : Number(data.budget),
    budget_min: Number(data.budgetMin || 0),
    condition: String(data.condition || '不限'),
    campus: String(data.campus || '北京大学'),
    owner_id: ctx.uid,
    created_at: nowText()
  };
  await mustInsert(T.demands, row, '发布求购');
  return ok({ item: toDemand(row) });
}

// ---------------------------------------------------------------- 交易

async function myTrades(uid) {
  const bought = rowsOf(await db.from(T.trades).select('*').eq('buyer_id', uid).limit(1000), '我买的交易');
  const sold = rowsOf(await db.from(T.trades).select('*').eq('seller_id', uid).limit(1000), '我卖的交易');
  const seen = {};
  const out = [];
  for (const row of bought.concat(sold)) {
    if (!seen[row.id]) {
      seen[row.id] = true;
      out.push(toTrade(row));
    }
  }
  return out;
}

async function listTrades(ctx) {
  return ok({ items: await myTrades(ctx.uid) });
}

function buildMessageRow(kind, trade, id, time, appointment) {
  let title = '';
  let body = '';
  if (kind === MSG_CREATED) {
    title = '交易已发起';
    body = trade.title + ' · ¥' + String(trade.price) + '，买家已联系你';
  } else if (kind === MSG_BOOKED) {
    title = '已预约面交';
    body = trade.title + ' · 面交时间：' + (appointment && appointment.length > 0 ? appointment : '待定');
  } else if (kind === MSG_DONE) {
    title = '交易已完成';
    body = trade.title + ' · ¥' + String(trade.price) + '，感谢使用校园流转';
  } else {
    return null;
  }
  return { id: id, trade_id: trade.id, kind: kind, title: title, body: body, time: time, read_by: [] };
}

async function createTrade(ctx, data) {
  const listingId = String(data.listingId || '');
  const row = firstOf(await db.from(T.listings).select('*').eq('id', listingId).limit(1), '商品');
  if (!row) {
    throw new ApiError('商品不存在', 'NOT_FOUND');
  }
  const listing = toListing(row);
  if (listing.sellerId === ctx.uid) {
    throw new ApiError('这是你发布的商品', 'OWN_LISTING');
  }
  const existing = rowsOf(await db.from(T.trades).select('*').eq('listing_id', listingId).limit(1000), '已有交易');
  for (const t of existing) {
    if (t.status === TRADE_DONE) {
      throw new ApiError('该商品已交易完成', 'ALREADY_SOLD');
    }
    if (t.status === TRADE_ONGOING) {
      throw new ApiError('该商品已有进行中的交易', 'TRADE_ONGOING');
    }
  }
  const time = nowText();
  const tradeRow = {
    id: newId('T'),
    listing_id: listing.id,
    title: listing.title,
    price: listing.price,
    status: TRADE_ONGOING,
    buyer_id: ctx.uid,
    seller_id: listing.sellerId,
    created_at: time,
    steps: [
      { label: '发布商品', time: time, note: '', state: STEP_DONE },
      { label: '买家已联系', time: time, note: '', state: STEP_DONE },
      { label: '交易进行中', time: '', note: MEETUP_NOTE, state: STEP_CURRENT },
      { label: '交易完成', time: '', note: '', state: STEP_TODO }
    ]
  };
  await mustInsert(T.trades, tradeRow, '发起交易');
  const msg = buildMessageRow(MSG_CREATED, toTrade(tradeRow), newId('M'), time, '');
  if (msg) {
    await mustInsert(T.messages, msg, '写入消息');
  }
  return ok({ item: toTrade(tradeRow) });
}

async function loadMyTrade(ctx, tradeId) {
  const row = firstOf(await db.from(T.trades).select('*').eq('id', String(tradeId || '')).limit(1), '交易');
  if (!row) {
    throw new ApiError('交易不存在', 'NOT_FOUND');
  }
  if (row.buyer_id !== ctx.uid && row.seller_id !== ctx.uid) {
    throw new ApiError('无权操作这笔交易', 'FORBIDDEN');
  }
  return row;
}

async function bookTrade(ctx, data) {
  const row = await loadMyTrade(ctx, data.tradeId);
  const appointment = String(data.appointment || '').trim();
  if (appointment.length === 0) {
    throw new ApiError('请填写面交时间', 'APPOINTMENT_EMPTY');
  }
  if (row.status === TRADE_DONE) {
    throw new ApiError('该交易已完成', 'TRADE_DONE');
  }
  const steps = parseJsonArray(row.steps).map(function (s) {
    if (s.state === STEP_CURRENT) {
      return { label: s.label, time: s.time, note: BOOK_PREFIX + appointment, state: s.state };
    }
    return s;
  });
  await mustUpdate(T.trades, { steps: steps }, [['id', row.id]], '预约面交');
  const updated = toTrade(Object.assign({}, row, { steps: steps }));
  const msg = buildMessageRow(MSG_BOOKED, updated, newId('M'), nowText(), appointment);
  if (msg) {
    await mustInsert(T.messages, msg, '写入消息');
  }
  return ok({ item: updated });
}

async function completeTrade(ctx, data) {
  const row = await loadMyTrade(ctx, data.tradeId);
  if (row.status === TRADE_DONE) {
    return ok({ item: toTrade(row) });
  }
  const time = nowText();
  const steps = parseJsonArray(row.steps).map(function (s) {
    if (s.state === STEP_CURRENT) {
      return { label: s.label, time: time, note: '', state: STEP_DONE };
    }
    if (s.state === STEP_TODO) {
      return { label: s.label, time: time, note: s.note, state: STEP_DONE };
    }
    return s;
  });
  await mustUpdate(T.trades, { steps: steps, status: TRADE_DONE }, [['id', row.id]], '确认完成');
  const updated = toTrade(Object.assign({}, row, { steps: steps, status: TRADE_DONE }));
  const msg = buildMessageRow(MSG_DONE, updated, newId('M'), time, '');
  if (msg) {
    await mustInsert(T.messages, msg, '写入消息');
  }
  return ok({ item: updated });
}

// ---------------------------------------------------------------- 收藏

async function favoriteIds(uid) {
  const row = firstOf(await db.from(T.favorites).select('*').eq('uid', uid).limit(1), '收藏');
  return row ? parseJsonArray(row.listing_ids) : [];
}

async function listFavorites(ctx) {
  return ok({ listingIds: await favoriteIds(ctx.uid) });
}

async function toggleFavorite(ctx, data) {
  const listingId = String(data.listingId || '');
  const ids = (await favoriteIds(ctx.uid)).slice();
  const idx = ids.indexOf(listingId);
  let favorited = false;
  if (idx >= 0) {
    ids.splice(idx, 1);
  } else {
    ids.push(listingId);
    favorited = true;
  }
  const exists = firstOf(await db.from(T.favorites).select('uid').eq('uid', ctx.uid).limit(1), '收藏');
  if (exists) {
    await mustUpdate(T.favorites, { listing_ids: ids }, [['uid', ctx.uid]], '更新收藏');
  } else {
    await mustInsert(T.favorites, { uid: ctx.uid, listing_ids: ids }, '创建收藏');
  }
  return ok({ listingIds: ids, favorited: favorited });
}

// ---------------------------------------------------------------- 消息

async function listMessages(ctx) {
  const trades = await myTrades(ctx.uid);
  const ids = trades.map(function (t) {
    return t.id;
  });
  const list = await selectIn(T.messages, 'trade_id', ids, '消息列表');
  const items = list.map(function (row) {
    return toMessage(row, ctx.uid);
  });
  items.sort(function (a, b) {
    return String(a.time || '').localeCompare(String(b.time || ''));
  });
  return ok({ items: items });
}

async function markMessageRead(ctx, data, all) {
  const trades = await myTrades(ctx.uid);
  const ids = trades.map(function (t) {
    return t.id;
  });
  const list = await selectIn(T.messages, 'trade_id', ids, '消息已读');
  const target = String(data.id || '');
  for (const row of list) {
    const readBy = parseJsonArray(row.read_by);
    if (readBy.indexOf(ctx.uid) >= 0) {
      continue;
    }
    if (all || row.id === target) {
      await mustUpdate(T.messages, { read_by: readBy.concat([ctx.uid]) }, [['id', row.id]], '标记已读');
    }
  }
  return ok({ items: [] });
}

// ---------------------------------------------------------------- 图片

const IMAGE_BUCKET = 'campus-images';
const IMAGE_TYPES = { jpg: 'image/jpeg', jpeg: 'image/jpeg', png: 'image/png', webp: 'image/webp' };

async function uploadImage(ctx, data) {
  const base64 = String(data.base64 || '');
  if (base64.length === 0) {
    throw new ApiError('图片内容为空', 'IMAGE_EMPTY');
  }
  const ext = String(data.ext || 'jpg').replace(/[^a-zA-Z0-9]/g, '').toLowerCase() || 'jpg';
  if (!IMAGE_TYPES[ext]) {
    throw new ApiError('仅支持 jpg / png / webp 图片', 'IMAGE_TYPE_UNSUPPORTED');
  }
  const buf = Buffer.from(base64, 'base64');
  if (buf.length > 2 * 1024 * 1024) {
    throw new ApiError('图片不能超过 2MB', 'IMAGE_TOO_LARGE');
  }
  const objectPath = ctx.uid + '/' + Date.now() + '_' + crypto.randomBytes(3).toString('hex') + '.' + ext;
  const bucket = app.storage.from(IMAGE_BUCKET);
  // node 端 SDK 的普通 upload 走 V3 签名分支，会把对象类型的 body 直接 JSON.stringify，
  // Buffer 会被存成 {"type":"Buffer","data":[...]} 文本（不是图片）。
  // 改用「签名直传」：uploadToSignedUrl 是匿名直传（withCredentials=false），Buffer 原样作为请求体。
  // createSignedUploadUrl 的请求本身没有 body，需要带上 content-type 才会走签名分支，否则报凭证缺失。
  bucket.setHeader('content-type', 'application/json');
  const signed = await bucket.createSignedUploadUrl(objectPath);
  if (signed.error || !signed.data || !signed.data.token) {
    throw new ApiError('图片上传失败：' + ((signed.error && signed.error.message) || '获取上传凭证失败'), 'IMAGE_UPLOAD_FAILED');
  }
  const res = await bucket.uploadToSignedUrl(objectPath, signed.data.token, buf, { contentType: IMAGE_TYPES[ext] });
  if (res.error) {
    throw new ApiError('图片上传失败：' + (res.error.message || '未知错误'), 'IMAGE_UPLOAD_FAILED');
  }
  const url = bucket.getPublicUrl(objectPath).data.publicUrl;
  return ok({ fileId: url, path: objectPath });
}

// ---------------------------------------------------------------- 分发

const PUBLIC_ACTIONS = {
  'auth.register': function (data) {
    return register(data);
  },
  'auth.login': function (data) {
    return login(data);
  },
  'listings.list': function () {
    return listListings();
  },
  'listings.detail': function (data) {
    return listingDetail(data);
  },
  'demands.list': function () {
    return listDemands();
  }
};

const AUTH_ACTIONS = {
  'auth.logout': function (ctx) {
    return logout(ctx);
  },
  'auth.me': function (ctx) {
    return me(ctx);
  },
  'auth.delete': function (ctx) {
    return deleteAccount(ctx);
  },
  'auth.clearData': function (ctx) {
    return clearAccountData(ctx);
  },
  'listings.publish': function (ctx, data) {
    return publishListing(ctx, data);
  },
  'demands.publish': function (ctx, data) {
    return publishDemand(ctx, data);
  },
  'trades.list': function (ctx) {
    return listTrades(ctx);
  },
  'trades.create': function (ctx, data) {
    return createTrade(ctx, data);
  },
  'trades.book': function (ctx, data) {
    return bookTrade(ctx, data);
  },
  'trades.complete': function (ctx, data) {
    return completeTrade(ctx, data);
  },
  'favorites.list': function (ctx) {
    return listFavorites(ctx);
  },
  'favorites.toggle': function (ctx, data) {
    return toggleFavorite(ctx, data);
  },
  'messages.list': function (ctx) {
    return listMessages(ctx);
  },
  'messages.read': function (ctx, data) {
    return markMessageRead(ctx, data, false);
  },
  'messages.readAll': function (ctx, data) {
    return markMessageRead(ctx, data, true);
  },
  'upload.image': function (ctx, data) {
    return uploadImage(ctx, data);
  }
};

exports.main = async (event) => {
  let result;
  try {
    await ensureSeeded();
    const req = parseRequest(event);
    const action = String(req.body.action || '');
    const data = req.body.data || {};

    if (Object.prototype.hasOwnProperty.call(PUBLIC_ACTIONS, action)) {
      result = await PUBLIC_ACTIONS[action](data);
    } else if (Object.prototype.hasOwnProperty.call(AUTH_ACTIONS, action)) {
      const ctx = await requireAuth(req.headers);
      result = await AUTH_ACTIONS[action](ctx, data);
    } else {
      result = fail('未知接口：' + action, 'UNKNOWN_ACTION');
    }
  } catch (err) {
    if (err instanceof ApiError) {
      result = fail(err.message, err.code);
    } else {
      result = fail('服务器开小差了：' + (err && err.message ? err.message : '未知错误'), 'INTERNAL');
    }
  }
  return reply(result);
};
