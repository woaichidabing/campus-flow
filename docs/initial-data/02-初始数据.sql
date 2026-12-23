-- ============================================================================
-- 校园闲置资源智能流转平台 · 初始数据（与云函数 ensureSeeded() 首次播种等价）
--
-- 内容：
--   cf_accounts  2 条  演示账号 U001 校园小达人 / U002 耳机发烧友（密码均为 123456）
--   cf_listings  2 条  联想笔记本 ¥1800（U001 发布）/ 索尼耳机 ¥599（U002 发布），均带云存储图片
--   cf_trades    2 条  T001 联想笔记本 · 进行中（U002 买 U001）；T002 索尼耳机 · 已完成（U001 买 U002）
--   cf_messages  2 条  MT001 交易已发起 / MT002 交易已完成
--   cf_sessions / cf_demands / cf_favorites 初始为空（注册 / 首次操作时由云函数写入）
--
-- 说明：
--   1. password_hash 为加盐 scrypt 哈希（格式「盐:哈希」，算法见云函数 hashPassword / verifyPassword），
--      这里保存的是可登录 123456 的真实哈希；如需换密码，用云函数 auth.register 注册新账号即可。
--   2. images 里的图片地址是现网 CloudBase 存储桶 campus-images 的公网 URL；
--      若迁到新环境，需把图片重新上传并把 URL 替换为新环境的地址。
--   3. 每条 INSERT 都带 ON CONFLICT DO NOTHING，重复执行不会报错、不会覆盖已有数据。
--   4. 执行方式：CloudBase 控制台 → 数据库 → SQL 编辑器，逐条执行；
--      或命令行逐条执行：tcb db execute -e woxihuanchibing-d5fi2q3b743afb0f --sql "<单条语句>"
-- ============================================================================

-- ---------------------------------------------------------------- 账号（2 条）
INSERT INTO cf_accounts (uid, phone, name, password_hash, created_at) VALUES
('U001', '13800138000', '校园小达人', '8e615f01fb1fb4f8cfb90a673aba8895:a9101dbbcf04a60ba013443396d2ff5ea6890bef06c41eccbb14806b072e56181beb83179cb5df87e879169b1cd66011c304813a286cce24920331dd031320b6', '12-10 02:09')
ON CONFLICT (uid) DO NOTHING;

INSERT INTO cf_accounts (uid, phone, name, password_hash, created_at) VALUES
('U002', '13900139000', '耳机发烧友', 'fa09efb67b7d27760159843f9b47d4fa:7d1c8827e0fea6c89ba742f26a13059f8f6a764b9c214211f18bebd43d6cb5e187367dec40db69d41039a5bab0b8cbca95ce770df4a32c8745447d98ecb34474', '12-10 02:09')
ON CONFLICT (uid) DO NOTHING;

-- ---------------------------------------------------------------- 商品（2 条）
INSERT INTO cf_listings (id, title, category, price, description, condition, campus, meetup_location, seller_id, images, created_at, status) VALUES
('L001', '联想笔记本', '电子产品', 1800, '使用不到一年，成色很好，支持面交。', '95新', '北京大学', '学生公寓3号楼', 'U001', '["https://woxihuanchibing-d5fi2q3b743afb0f.api.tcloudbasegateway.com/v1/storages/object/public/campus-images/U001/1797468506115_60b880.jpg"]'::jsonb, '2026-11-30 09:00', '在售')
ON CONFLICT (id) DO NOTHING;

INSERT INTO cf_listings (id, title, category, price, description, condition, campus, meetup_location, seller_id, images, created_at, status) VALUES
('L002', '索尼耳机', '电子产品', 599, '头戴式降噪耳机，配件齐全。', '9成新', '北京大学', '图书馆门口', 'U002', '["https://woxihuanchibing-d5fi2q3b743afb0f.api.tcloudbasegateway.com/v1/storages/object/public/campus-images/U002/1797468508124_b69e21.jpg"]'::jsonb, '2026-11-30 10:30', '在售')
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------- 交易（2 条）
INSERT INTO cf_trades (id, listing_id, title, price, status, steps, buyer_id, seller_id, created_at) VALUES
('T001', 'L001', '联想笔记本', 1800, '进行中', '[{"label":"发布商品","time":"04-15 10:20","note":"","state":"done"},{"label":"买家已联系","time":"04-15 11:00","note":"","state":"done"},{"label":"交易进行中","time":"","note":"请按约定时间面交","state":"current"},{"label":"交易完成","time":"","note":"","state":"todo"}]'::jsonb, 'U002', 'U001', '04-15 10:20')
ON CONFLICT (id) DO NOTHING;

INSERT INTO cf_trades (id, listing_id, title, price, status, steps, buyer_id, seller_id, created_at) VALUES
('T002', 'L002', '索尼耳机', 599, '已完成', '[{"label":"发布商品","time":"04-12 09:30","note":"","state":"done"},{"label":"买家已联系","time":"04-12 10:15","note":"","state":"done"},{"label":"交易进行中","time":"04-12 14:00","note":"","state":"done"},{"label":"交易完成","time":"04-12 18:20","note":"","state":"done"}]'::jsonb, 'U001', 'U002', '04-12 09:30')
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------- 消息（2 条）
INSERT INTO cf_messages (id, trade_id, kind, title, body, time, read_by) VALUES
('MT002', 'T002', 'done', '交易已完成', '索尼耳机 · ¥599，感谢使用校园流转', '04-12 18:20', '["U001","U002"]'::jsonb)
ON CONFLICT (id) DO NOTHING;

INSERT INTO cf_messages (id, trade_id, kind, title, body, time, read_by) VALUES
('MT001', 'T001', 'created', '交易已发起', '联想笔记本 · ¥1800，买家已联系你', '04-15 11:00', '["U001","U002"]'::jsonb)
ON CONFLICT (id) DO NOTHING;