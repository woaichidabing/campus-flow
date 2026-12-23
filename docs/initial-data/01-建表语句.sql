-- ============================================================================
-- 校园闲置资源智能流转平台 · 云数据库建表语句
-- 数据库：腾讯云 CloudBase（PostgreSQL 模式，地域 ap-shanghai）
-- 环境 ID：woxihuanchibing-d5fi2q3b743afb0f
--
-- 说明：
--   1. 共 7 张业务表，统一使用 cf_ 前缀，避免与其他项目重名。
--   2. 主键均为 text（业务 ID，由云函数生成：U001 / L1797469xxx_ab12cd 这类格式）。
--   3. 时间字段为 text（展示口径「MM-DD HH:mm」或「YYYY-MM-DD HH:mm」，与 App 端一致），
--      不做时区换算；仅 cf_sessions.expires_at 使用 timestamptz 做登录态过期判断。
--   4. 数组 / 对象类字段（images、steps、read_by、listing_ids）使用 jsonb。
--   5. 执行方式：CloudBase 控制台 → 数据库 → SQL 编辑器，逐条执行；
--      或命令行逐条执行：tcb db execute -e woxihuanchibing-d5fi2q3b743afb0f --sql "<单条语句>"
--      （本文件已用 CREATE TABLE IF NOT EXISTS，重复执行不会破坏已有表）
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. 账号表：手机号唯一，密码以「盐:scrypt 哈希」存储，不存明文
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cf_accounts (
  uid           text PRIMARY KEY,
  phone         text NOT NULL UNIQUE,
  name          text NOT NULL,
  password_hash text NOT NULL,
  created_at    text NOT NULL DEFAULT ''
);

-- ----------------------------------------------------------------------------
-- 2. 会话表：登录后签发随机 token，有效期 30 天；退出登录删除对应行
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cf_sessions (
  token      text PRIMARY KEY,
  uid        text NOT NULL,
  expires_at timestamp with time zone NOT NULL
);

-- ----------------------------------------------------------------------------
-- 3. 商品表：卖家发布的闲置商品；sold 状态由 cf_trades 中「已完成」交易推导，不落库
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cf_listings (
  id              text PRIMARY KEY,
  title           text NOT NULL,
  category        text NOT NULL DEFAULT '',
  price           numeric NOT NULL DEFAULT 0,
  description     text NOT NULL DEFAULT '',
  condition       text NOT NULL DEFAULT '',
  campus          text NOT NULL DEFAULT '',
  meetup_location text NOT NULL DEFAULT '',
  seller_id       text NOT NULL,
  images          jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at      text NOT NULL DEFAULT '',
  status          text NOT NULL DEFAULT '在售'
);

-- ----------------------------------------------------------------------------
-- 4. 求购表：买家发布的口语化需求，经端侧规则提取为结构化字段后落库
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cf_demands (
  id         text PRIMARY KEY,
  text       text NOT NULL,
  category   text NOT NULL DEFAULT '',
  budget     numeric,
  budget_min numeric NOT NULL DEFAULT 0,
  condition  text NOT NULL DEFAULT '',
  campus     text NOT NULL DEFAULT '',
  owner_id   text NOT NULL,
  created_at text NOT NULL DEFAULT ''
);

-- ----------------------------------------------------------------------------
-- 5. 交易表：买家发起交易时生成；steps 为四步时间线（发布商品→买家已联系→交易进行中→交易完成）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cf_trades (
  id         text PRIMARY KEY,
  listing_id text NOT NULL,
  title      text NOT NULL,
  price      numeric NOT NULL DEFAULT 0,
  status     text NOT NULL,
  steps      jsonb NOT NULL DEFAULT '[]'::jsonb,
  buyer_id   text NOT NULL,
  seller_id  text NOT NULL,
  created_at text NOT NULL DEFAULT ''
);

-- ----------------------------------------------------------------------------
-- 6. 收藏表：每个账号一行，listing_ids 保存收藏的商品 ID 数组
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cf_favorites (
  uid         text PRIMARY KEY,
  listing_ids jsonb NOT NULL DEFAULT '[]'::jsonb
);

-- ----------------------------------------------------------------------------
-- 7. 消息表：交易动态消息（created 已发起 / booked 已预约面交 / done 已完成）
--    read_by 保存已读该消息的 uid 数组，实现按账号的未读计数
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cf_messages (
  id       text PRIMARY KEY,
  trade_id text NOT NULL,
  kind     text NOT NULL,
  title    text NOT NULL,
  body     text NOT NULL,
  time     text NOT NULL,
  read_by  jsonb NOT NULL DEFAULT '[]'::jsonb
);