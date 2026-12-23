# 校园闲置资源智能流转平台

> HarmonyOS 原生应用（ArkTS / ArkUI）· 腾讯云 CloudBase 云端数据 · 规则驱动、理由可解释的「求购 ↔ 商品」智能匹配

面向校园场景的闲置物品**双向**流转平台：卖家可以发布闲置商品，买家也可以发一句口语化的求购需求，平台把需求拆成结构化条件，用可解释的规则匹配引擎主动找出「需求 ↔ 商品」的对应关系，并逐条给出匹配理由。

- **双向供需**：既支持「卖家挂闲置」，也支持「买家发我想买什么」；系统自动识别品类、预算、关键词、成色、校区后在在售商品中匹配。
- **理由可解释**：每条推荐都有 0–100 的匹配分和逐条理由（如「商品类别一致（电子产品）」「标题/描述命中『笔记本』」「同校区可面交」），不是黑盒。
- **真实上云**：账号、商品、求购、交易、收藏、消息全部存云端（CloudBase PostgreSQL 模式，7 张表）；商品图片上传云存储桶 `campus-images`；换账号数据隔离，未登录也能浏览公开广场。
- **不依赖外部 AI API**：匹配、需求提取、统计等全部是端侧可单测的纯函数，并有 20 需求 × 40 商品的人工标注评估集跑分。

## 目录（对应课程要求）

| 课程要求 | 对应章节 |
| --- | --- |
| 截图 | [二、界面截图](#二界面截图) |
| 云数据库的设计 | [五、云数据库设计](#五云数据库设计) |
| 云函数的设计 | [六、云函数设计](#六云函数设计) |
| 项目结构 | [三、项目结构](#三项目结构) |
| 安装说明 | [八、安装说明](#八安装说明) |
| 运行环境 | [四、运行环境](#四运行环境) |
| 服务器上的功能 | [七、服务器上的功能](#七服务器上的功能) |
| 初始数据（存到云盘）云盘链接 | [九、初始数据（云盘链接）](#九初始数据云盘链接) |

其他章节：[一、项目简介与功能清单](#一项目简介与功能清单) · [十、匹配引擎与测试质量](#十匹配引擎与测试质量) · [十一、关键口径与设计约定](#十一关键口径与设计约定) · [十二、已知限制与设计文档](#十二已知限制与设计文档)

---

## 一、项目简介与功能清单

**技术栈一览**

| 层 | 选型 |
| --- | --- |
| 端侧 | HarmonyOS 原生 ArkTS + ArkUI 声明式 UI（原生组件，非 HTML / WebView 套壳），单入口 `Navigation` + `NavPathStack` 路由 |
| 云端 | 腾讯云 CloudBase：HTTP 云函数 `campus-api`（Node.js 18，单函数 21 个 action）+ PostgreSQL 数据库（7 张表）+ 云存储桶 `campus-images` |
| 匹配 | 端侧纯函数规则引擎 `service/Match.ets`：硬过滤 + 五维加权（类别 35 / 价格 25 / 关键词 20 / 成色 10 / 校区 10） |
| 测试 | 原生 Node 跑 14 个 `*.test.ts`（429 条断言）+ 评估集 `scripts/eval-match.mjs` |

**功能清单**

| 模块 | 已实现内容 |
| --- | --- |
| 首页 / 分类 | 商品浏览、关键词搜索、分类筛选（全部 / 电子产品 / 学习用品 / 生活用品）、推荐卡片、求购专区 / 智能匹配 / 数据统计入口 |
| 商品详情 | 大图、标题、价格、成色、描述、卖家昵称、面交地点、收藏、分享（复制文案到剪贴板）、立即联系；自己发布的商品不可交易、已售出显示「已售出」 |
| 发布闲置 | 标题、分类、成色、价格、描述、面交地点；相册选图（最多 9 张，逐张上传云存储后发布） |
| 求购专区 | 输入一句口语需求，自动识别品类 / 预算，发布后直接进入智能匹配结果页 |
| 智能匹配 | 硬过滤 + 五维加权评分 + 排序 + 逐维度理由 + 换一批；排除自己发布的商品与已售出的商品 |
| 收藏 | 收藏 / 取消收藏，云端按账号保存 |
| 交易管理 | 发起交易（立即联系）、预约面交、确认交易完成、四步时间线、进行中 / 已完成筛选 |
| 消息 | 交易动态消息（已发起 / 已预约面交 / 已完成）、未读角标、单条已读、全部已读 |
| 个人中心 | 头像 / 昵称 / 手机号、发布 / 收藏 / 交易统计、我的发布、我的订单、地址管理、校园认证、数据统计、设置 |
| 校园信息 / 地址管理 | 切换校区、交易地点推荐、常用面交地点（本地按账号分开保存，预约时自动预填） |
| 数据统计 | 交易总量、环保减排、交易趋势、热门品类 |
| 账号 | 手机号 + 密码登录（演示账号一键填入）、注册（注册即登录）、退出登录、注销账号、清除当前账号数据 |
| 离线只读 | 请求失败（断网 / 超时 / DNS）进入 `offline` 状态：顶部橙色横幅「离线模式 · 仅可浏览，发布与交易操作已暂停」，读本地缓存并拦截写操作 |
| 图片上云 | 发布页选图 → 云函数校验并签名直传存储桶 → 返回公网 URL 写入商品 `images` |

**演示账号（非真实学生认证）**

| 手机号 | 密码 | 昵称 | uid |
| --- | --- | --- | --- |
| 13800138000 | 123456 | 校园小达人 | U001 |
| 13900139000 | 123456 | 耳机发烧友 | U002 |

> 登录页有「演示账号 · 非真实学生认证」提示，点「点此一键填入」可直接填好 `13800138000 / 123456`；也可以点「去注册」用新手机号注册（密码 ≥ 6 位，注册成功即自动登录）。

---

## 二、界面截图

以下截图均为本应用在模拟器（Mate 90 Pro，1280×2832）实际运行时的界面截图，压缩为 600px 宽 JPG 存放于 `docs/screenshots/`。

| 首页 | 分类 | 商品详情 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01-home.jpg" width="230" alt="首页"><br>首页：智能匹配入口 · 求购专区 · 推荐商品 | <img src="docs/screenshots/02-category.jpg" width="230" alt="分类"><br>分类：按品类筛选在售商品 | <img src="docs/screenshots/03-detail.jpg" width="230" alt="商品详情"><br>商品详情：云存储大图、卖家、面交地点 | 

| 发布闲置 | 求购专区 | 智能匹配结果 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/04-publish.jpg" width="230" alt="发布闲置"><br>发布闲置：选图（最多 9 张）与表单 | <img src="docs/screenshots/05-want.jpg" width="230" alt="求购专区"><br>求购专区：口语需求自动识别品类 | <img src="docs/screenshots/06-match.jpg" width="230" alt="智能匹配结果"><br>智能匹配：匹配度圆环 + 逐条理由 + 换一批 |

| 交易管理 | 消息中心 | 个人中心 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/07-trade.jpg" width="230" alt="交易管理"><br>交易管理：四步时间线、预约面交、确认完成 | <img src="docs/screenshots/08-messages.jpg" width="230" alt="消息中心"><br>消息：交易动态、未读角标与红点 | <img src="docs/screenshots/09-profile.jpg" width="230" alt="个人中心"><br>个人中心：发布 / 收藏 / 交易统计与菜单 |

| 登录 | 设置 |
| :---: | :---: |
| <img src="docs/screenshots/10-login.jpg" width="230" alt="登录"><br>登录：演示账号提示与一键填入 | <img src="docs/screenshots/11-settings.jpg" width="230" alt="设置"><br>设置：退出登录、注销账号、清除当前账号数据 |

> 说明：截图来自开发过程中的多个实机验收节点（功能与现版本一致，部分页面数据为当时的演示数据）。

---

## 三、项目结构

```
campus-flow/                          ← 代码仓库根目录（git main 分支）
├── AppScope/app.json5                应用级配置（bundleName、versionName 0.1.0）
├── build-profile.json5               SDK 版本与构建配置
├── hvigorfile.ts / oh-package.json5  构建与依赖声明（devDeps：@ohos/hypium、@ohos/hamock）
├── cloudfunctions/
│   └── campus-api/                   云函数（所有服务器逻辑都在这里）
│       ├── index.js                  约 960 行：21 个 action、鉴权、存储、播种
│       └── package.json              @cloudbase/node-sdk 4.2.1
├── entry/src/main/
│   ├── module.json5                  权限（INTERNET、GET_NETWORK_INFO）、入口 EntryAbility
│   ├── ets/
│   │   ├── entryability/EntryAbility.ets   初始化 AppStore → 加载 pages/Index
│   │   ├── pages/           （17）   页面（清单见下）
│   │   ├── components/      （9）    通用组件
│   │   ├── service/         （16）   业务 / 数据 / 匹配纯函数（清单见下）
│   │   ├── model/           （5）    Account / Demand / Listing / Message / Trade
│   │   ├── data/            （3）    Campus / Categories / SeedData
│   │   └── common/Theme.ets          配色、圆角、阴影统一常量
│   └── resources/                    图标、启动图、颜色、字符串资源
├── tests/                   （14）   *.test.ts 纯逻辑单元测试
├── scripts/                          0-emulator / 1-build / 2-deploy / 3-shot(.bat)
│                                     build / deploy / emulator / shot(.ps1)
│                                     unit-test.mjs（单测）· eval-match.mjs + eval-data.json（匹配评估）
├── docs/
│   ├── screenshots/                  README 截图（01-home.jpg ~ 11-settings.jpg）
│   └── initial-data/                 01-建表语句.sql · 02-初始数据.sql · 03-初始数据说明.md
├── .gitignore
└── README.md
```

> 课程设计过程文档（`01-项目概述.md` ~ `10-UI设计基准.md`、`匹配评估报告-v1.md`、`REVIEW.md`）保存在本地主目录，不随代码仓库提交；与运行相关的资料已整理进本 README 与 `docs/`。

### 页面清单（17 个页面）

底部 5 个主入口：**首页 / 分类 / 发布（中间蓝色圆形凸起）/ 消息 / 我的**；全部页面挂在 `Index.ets` 的单一 `Navigation` 容器上，用 `NavPathStack` 路由。

| 页面 | 文件 | 入口 |
| --- | --- | --- |
| 首页 / 分类 | `Index.ets` | 底部 tab「首页」「分类」 |
| 发布闲置 | `PublishPage.ets` | 底部中间「+」 |
| 消息 | `MessagePage.ets` | 底部 tab「消息」 |
| 我的（个人中心） | `ProfilePage.ets` | 底部 tab「我的」 |
| 商品详情 | `DetailPage.ets` | 点任意商品卡片 |
| 求购专区 | `WantPage.ets` | 首页「求购专区」 |
| 匹配结果 | `MatchPage.ets` | 求购发布后 / 首页智能匹配入口 / 收藏页 |
| 收藏 | `FavoritesPage.ets` | 个人中心 |
| 交易管理 | `TradePage.ets` | 详情「立即联系」/ 我的订单 / 消息 |
| 我的发布 | `MyPublishPage.ets` | 个人中心 |
| 校园信息 | `CampusPage.ets` | 首页校区名 / 地址管理 |
| 地址管理 | `AddressPage.ets` | 个人中心 |
| 校园认证 | `VerifyPage.ets` | 个人中心（展示「未认证 · 演示账号 · 非真实学生认证」） |
| 数据统计 | `StatsPage.ets` | 个人中心 |
| 设置 | `SettingsPage.ets` | 个人中心（关于、退出登录、注销账号、清除当前账号数据） |
| 登录 | `LoginPage.ets` | 未登录点写操作 / 设置页或个人中心「去登录」 |
| 注册 | `RegisterPage.ets` | 登录页「去注册」 |

### 组件与业务模块

| 目录 | 文件 | 职责 |
| --- | --- | --- |
| `components/` | `NavBar` `PillButton` `ProductCard` `ProductRow` `HomeTabBar` `CategoryTab` `Chip` `FormRow` `TimelineItem` | 导航栏、胶囊按钮、商品卡片 / 行、底部 tab 栏、分类 tab、标签、表单行、交易时间线 |
| `service/` | `Api.ets` | HTTP 网关客户端：`POST {action,data}`、Bearer 令牌、超时（连接 8s / 读取 12s）与 offline 收敛 |
| | `CloudStore.ets` | 云端业务调用：登录注册、退出 / 注销 / 清数据、商品、求购、交易、收藏、消息、图片上传 |
| | `CloudFlow.ets` | 云端行 → 模型纯函数转换；图片扩展名 / 大小校验 |
| | `AppStore.ets` | 应用级单例：`LocalStore` + `Session` + `@StorageProp` 版本号跨页面刷新 |
| | `LocalStore.ets` | 本地缓存（Preferences）：商品 / 求购 / 收藏 / 交易 / 消息；校区与面交地点按 `键_uid` 隔离 |
| | `Session.ets` | 登录态（token + 账号信息） |
| | `Bootstrap.ets` | 启动播种纯函数（种子注入、图片重绑，本地版兼容保留） |
| | `Match.ets` | 匹配引擎：预算解析、同义词词典、评分、理由、排序 |
| | `Extract.ets` | 求购口语文本 → 品类 / 预算等结构化字段 |
| | `Query.ets` | 搜索、分类筛选、收藏排序、我的发布、个人中心统计等纯函数 |
| | `TradeFlow.ets` | 交易状态判断（进行中 / 已完成 / 重复发起拦截） |
| | `MessageFlow.ets` | 消息构造、未读数、已读标记纯函数 |
| | `PublishFlow.ets` | 发布页图片增删、保序去重、上限 9 张 |
| | `CampusFlow.ets` | 校区 / 面交地点校验与预填 |
| | `Stats.ets` | 数据统计计算 |
| | `ShareFlow.ets` | 分享文案拼装 |

---

## 四、运行环境

### 4.1 端侧（HarmonyOS）

| 项 | 版本 / 配置 |
| --- | --- |
| 开发工具 | DevEco Studio 26.0.0.851（Windows） |
| 操作系统 | Windows 10 / 11 x64（本机 Windows） |
| HarmonyOS SDK | 26.0.0（`targetSdkVersion: 26.0.0`） |
| 兼容 SDK | `compatibleSdkVersion: 6.1.1(24)`，`runtimeOS: HarmonyOS` |
| 编程语言 / UI | ArkTS（严格模式）+ ArkUI 声明式 UI |
| 应用包名 | `com.campus.circulation` |
| 应用版本 | `versionName: 0.1.0`，`versionCode: 1000000`（设置页展示「版本 1.0.0」） |
| 入口 Ability | `EntryAbility`（`mainElement`） |
| 设备类型 | `phone` / `tablet` / `2in1` |
| 权限 | `ohos.permission.INTERNET`、`ohos.permission.GET_NETWORK_INFO` |
| 构建工具 | hvigor（DevEco 自带）+ ohpm；测试依赖 `@ohos.hypium 1.0.25`、`@ohos.hamock 1.0.0` |
| 运行设备 | 模拟器 `Mate 90 Pro`（1280×2832），或 HarmonyOS 真机 |
| Node.js | v24.14.1（DevEco 自带 Node，跑单测 / 评估 / hvigor 用） |

### 4.2 云端（腾讯云 CloudBase）

| 项 | 值 |
| --- | --- |
| 云环境 ID | `woxihuanchibing-d5fi2q3b743afb0f` |
| 地域 / 数据库模式 | `ap-shanghai` / PostgreSQL 模式 |
| 套餐 | 体验版（有效期至 2027-05） |
| HTTP 网关地址 | `https://woxihuanchibing-d5fi2q3b743afb0f-1469510868.ap-shanghai.app.tcloudbase.com/campus` |
| 云函数 | `campus-api`，运行时 `Nodejs18.15`，依赖 `@cloudbase/node-sdk 4.2.1` |
| 存储桶 | `campus-images`（公开读，单文件 ≤ 5MB，允许 `image/png` `image/jpeg` `image/webp`） |
| 部署 / 管理 CLI | `tcb`（CloudBase CLI 3.10.0） |

> 网关地址写在 `entry/src/main/ets/service/Api.ets` 的 `API_URL` 常量里，换环境只需改这一处并重新部署云函数。本机开发时 Node 使用 DevEco 自带路径 `D:\devecostudio-windows-26.0.0.851\DevEco Studio\tools\node\node.exe`。

---

## 五、云数据库设计

数据库为 CloudBase PostgreSQL 模式，共 **7 张业务表**（统一 `cf_` 前缀，避免与其他项目重名）、**47 个字段**；另有 1 个云存储桶 `campus-images` 及其 2 条 RLS 策略。

### 5.1 表总览与关系

| 表名 | 作用 | 主键 | 关联字段 | 初始行数 |
| --- | --- | --- | --- | --- |
| `cf_accounts` | 账号 | `uid`（`phone` 唯一） | — | 2 |
| `cf_sessions` | 登录会话（30 天有效） | `token` | `uid` → `cf_accounts.uid` | 0（登录时写入） |
| `cf_listings` | 闲置商品 | `id` | `seller_id` → `cf_accounts.uid` | 2 |
| `cf_demands` | 求购需求 | `id` | `owner_id` → `cf_accounts.uid` | 0 |
| `cf_trades` | 交易单 + 时间线 | `id` | `listing_id` → `cf_listings.id`；`buyer_id` / `seller_id` → `cf_accounts.uid` | 2 |
| `cf_favorites` | 每个账号的收藏列表 | `uid` | `uid` → `cf_accounts.uid` | 0（注册 / 首次收藏时写入） |
| `cf_messages` | 交易动态消息 | `id` | `trade_id` → `cf_trades.id` | 2 |

```mermaid
erDiagram
    cf_accounts ||--o{ cf_sessions : "登录会话 uid"
    cf_accounts ||--o{ cf_listings : "发布 seller_id"
    cf_accounts ||--o{ cf_demands : "求购 owner_id"
    cf_accounts ||--o{ cf_favorites : "收藏 uid"
    cf_accounts ||--o{ cf_trades : "买家 buyer_id / 卖家 seller_id"
    cf_listings ||--o{ cf_trades : "交易 listing_id"
    cf_trades ||--o{ cf_messages : "动态 trade_id"
```

> 表之间**未建物理外键**，关联一致性由云函数保证（如删除账号时按顺序清理全部关联数据）。数组 / 对象类字段用 `jsonb`；业务时间字段用 `text`（展示口径 `MM-DD HH:mm`，与 App 端一致），仅会话过期时间用 `timestamptz`。

### 5.2 各表字段设计

**① `cf_accounts` 账号表**

| 字段 | 类型 | 约束 / 默认值 | 说明 |
| --- | --- | --- | --- |
| `uid` | text | PRIMARY KEY | 账号 ID：种子 `U001` / `U002`；注册按现有最大序号 +1 生成 `U003`… |
| `phone` | text | NOT NULL，UNIQUE | 11 位手机号，登录账号 |
| `name` | text | NOT NULL | 昵称（≤ 10 个字） |
| `password_hash` | text | NOT NULL | 加盐 scrypt 哈希，格式「16 字节随机盐 hex : 64 字节哈希 hex」，不存明文 |
| `created_at` | text | NOT NULL，DEFAULT `''` | 注册时间 `MM-DD HH:mm` |

**② `cf_sessions` 会话表**

| 字段 | 类型 | 约束 / 默认值 | 说明 |
| --- | --- | --- | --- |
| `token` | text | PRIMARY KEY | 随机 24 字节 → 48 位十六进制，登录响应返回 |
| `uid` | text | NOT NULL | 所属账号，对应 `cf_accounts.uid` |
| `expires_at` | timestamptz | NOT NULL | 过期时间 = 签发时间 + 30 天；过期请求会被删除会话并返回 `TOKEN_EXPIRED` |

**③ `cf_listings` 商品表**

| 字段 | 类型 | 约束 / 默认值 | 说明 |
| --- | --- | --- | --- |
| `id` | text | PRIMARY KEY | 种子 `L001` / `L002`；新发布为 `L<毫秒时间戳>_<6位随机hex>` |
| `title` | text | NOT NULL | 商品标题 |
| `category` | text | NOT NULL，DEFAULT `''` | 品类：电子产品 / 学习用品 / 生活用品 / 其他 |
| `price` | numeric | NOT NULL，DEFAULT `0` | 价格（元） |
| `description` | text | NOT NULL，DEFAULT `''` | 商品描述 |
| `condition` | text | NOT NULL，DEFAULT `''` | 成色：全新 / 95新 / 9成新 / 8成新 |
| `campus` | text | NOT NULL，DEFAULT `''` | 校区（如「北京大学」） |
| `meetup_location` | text | NOT NULL，DEFAULT `''` | 建议面交地点（如「图书馆门口」） |
| `seller_id` | text | NOT NULL | 发布者 uid，对应 `cf_accounts.uid` |
| `images` | jsonb | NOT NULL，DEFAULT `'[]'::jsonb` | 图片公网 URL 数组（最多 9 张）；旧数据可能是 `cloud://` fileID，接口层会换临时链接 |
| `created_at` | text | NOT NULL，DEFAULT `''` | 发布时间（种子为 `YYYY-MM-DD HH:mm`，新发布为 `MM-DD HH:mm`） |
| `status` | text | NOT NULL，DEFAULT `'在售'` | 商品状态；目前仅写 `在售`，**是否已售出不落库**，由 `cf_trades` 中该商品存在「已完成」交易实时推导为 `sold: true` |

**④ `cf_demands` 求购表**

| 字段 | 类型 | 约束 / 默认值 | 说明 |
| --- | --- | --- | --- |
| `id` | text | PRIMARY KEY | `D<毫秒时间戳>_<6位随机hex>` |
| `text` | text | NOT NULL | 买家的口语化需求原文 |
| `category` | text | NOT NULL，DEFAULT `''` | 端侧 `Extract.ets` 识别出的品类；未识别为「未识别」 |
| `budget` | numeric | 可空（NULL） | 预算上限；未提预算为 NULL（匹配时不作价格要求） |
| `budget_min` | numeric | NOT NULL，DEFAULT `0` | 预算下限 |
| `condition` | text | NOT NULL，DEFAULT `''` | 期望成色（全新 / 95新 / 8成新 / 不限） |
| `campus` | text | NOT NULL，DEFAULT `''` | 校区 |
| `owner_id` | text | NOT NULL | 求购人 uid，对应 `cf_accounts.uid` |
| `created_at` | text | NOT NULL，DEFAULT `''` | 发布时间 `MM-DD HH:mm` |

**⑤ `cf_trades` 交易表**

| 字段 | 类型 | 约束 / 默认值 | 说明 |
| --- | --- | --- | --- |
| `id` | text | PRIMARY KEY | 种子 `T001` / `T002`；新发起为 `T<毫秒时间戳>_<6位随机hex>` |
| `listing_id` | text | NOT NULL | 交易的商品 id，对应 `cf_listings.id` |
| `title` | text | NOT NULL | 下单时的商品标题快照 |
| `price` | numeric | NOT NULL，DEFAULT `0` | 下单时的价格快照 |
| `status` | text | NOT NULL | `进行中` / `已完成`（同一商品不允许同时存在两笔进行中交易） |
| `steps` | jsonb | NOT NULL，DEFAULT `'[]'::jsonb` | 四步时间线数组：`[{label, time, note, state}]`，`label` 依次为「发布商品 → 买家已联系 → 交易进行中 → 交易完成」，`state` 取 `done` / `current` / `todo` |
| `buyer_id` | text | NOT NULL | 买家 uid（发起交易的人） |
| `seller_id` | text | NOT NULL | 卖家 uid（商品发布者） |
| `created_at` | text | NOT NULL，DEFAULT `''` | 交易发起时间 `MM-DD HH:mm` |

**⑥ `cf_favorites` 收藏表**

| 字段 | 类型 | 约束 / 默认值 | 说明 |
| --- | --- | --- | --- |
| `uid` | text | PRIMARY KEY | 账号 uid，一个账号一行 |
| `listing_ids` | jsonb | NOT NULL，DEFAULT `'[]'::jsonb` | 收藏的商品 id 数组（字符串数组） |

**⑦ `cf_messages` 消息表**

| 字段 | 类型 | 约束 / 默认值 | 说明 |
| --- | --- | --- | --- |
| `id` | text | PRIMARY KEY | 种子 `MT001` / `MT002`；运行时为 `M<毫秒时间戳>_<6位随机hex>` |
| `trade_id` | text | NOT NULL | 所属交易，对应 `cf_trades.id` |
| `kind` | text | NOT NULL | 消息类型：`created`（交易已发起）/ `booked`（已预约面交）/ `done`（交易已完成） |
| `title` | text | NOT NULL | 消息标题，如「交易已发起」 |
| `body` | text | NOT NULL | 消息正文，如「联想笔记本 · ¥1800，买家已联系你」 |
| `time` | text | NOT NULL | 消息时间 `MM-DD HH:mm` |
| `read_by` | jsonb | NOT NULL，DEFAULT `'[]'::jsonb` | 已读该消息的 uid 数组；`toMessage` 判断 `read` 即是否包含当前 uid，未读条数驱动底部角标与红点 |

### 5.3 云存储桶 `campus-images`

| 项 | 值 |
| --- | --- |
| 桶 ID / 名称 | `campus-images` |
| 访问权限 | `public = true`（公开读） |
| 单文件上限 | 5,242,880 字节（5 MB） |
| 允许 MIME | `image/png`、`image/jpeg`、`image/webp` |
| 对象路径规则 | `<uid>/<毫秒时间戳>_<6位随机hex>.<ext>`（如 `U001/1797468506115_60b880.jpg`） |
| 公网 URL | `https://<env>.api.tcloudbasegateway.com/v1/storages/object/public/campus-images/<对象路径>` |

**RLS 策略（表 `storage.objects`）**

| 策略名 | 命令 | 角色 | 条件 |
| --- | --- | --- | --- |
| `campus_images_public_read` | SELECT | `anon`, `authenticated` | `USING (bucket_id = 'campus-images')` |
| `campus_images_insert` | INSERT | `anon`, `authenticated` | `WITH CHECK (bucket_id = 'campus-images')` |

> 桶上限 5 MB，但云函数 `upload.image` 在服务端额外限定解码后 **≤ 2 MB** 且扩展名只能是 `jpg / jpeg / png / webp`，所以实际生效的图片上限是 2 MB。

### 5.4 建表语句与初始数据文件

- 建表 SQL：`docs/initial-data/01-建表语句.sql`（7 条 `CREATE TABLE IF NOT EXISTS`，与线上 `information_schema` 核对一致）。
- 初始数据 SQL：`docs/initial-data/02-初始数据.sql`（演示账号、种子商品、种子交易、种子消息，已实测可执行且幂等）。
- 云盘下载与导入步骤见 [九、初始数据（云盘链接）](#九初始数据云盘链接)。

---

## 六、云函数设计

### 6.1 文件与总体结构

云函数只有一个：`cloudfunctions/campus-api/`（`index.js` 约 960 行 + `package.json`），是一个 **CloudBase HTTP 事件函数**，运行时 `Nodejs18.15`，依赖 `@cloudbase/node-sdk 4.2.1`。

```
HTTP POST /campus  ──► exports.main(event)
                          │
                          ├─ 1. ensureSeeded()      首次调用且无 U001 时幂等播种演示数据
                          ├─ 2. parseRequest(event)  兼容 HTTP 网关事件与直接调用，解析 body / headers
                          ├─ 3. 白名单分发
                          │      ├─ PUBLIC_ACTIONS（5 个，无需登录）
                          │      └─ AUTH_ACTIONS（16 个）──► requireAuth(headers) 校验 Bearer token
                          ├─ 4. 业务函数（db.from(T.xxx) 读写 PostgreSQL + app.storage 操作存储桶）
                          └─ 5. 统一包装
                                成功 → ok(data)  = { statusCode: 200, body: {"ok":true,"data":...} }
                                失败 → fail(msg, code)（ApiError）；未知异常 → INTERNAL
```

### 6.2 请求 / 响应协议

| 项 | 约定 |
| --- | --- |
| 地址 | `POST https://woxihuanchibing-d5fi2q3b743afb0f-1469510868.ap-shanghai.app.tcloudbase.com/campus` |
| 请求体 | JSON：`{ "action": "<模块.动作>", "data": { ... } }` |
| 鉴权头 | `Authorization: Bearer <token>`（登录接口返回的 token，存于 `cf_sessions`） |
| 成功响应 | HTTP 200，`{ "ok": true, "data": ... }` |
| 业务失败 | HTTP 200，`{ "ok": false, "error": "中文提示", "code": "错误码" }` |
| 未知接口 | `UNKNOWN_ACTION`；未捕获异常统一为 `INTERNAL`（「服务器开小差了：…」） |
| 数据库错误 | 统一捕获为 `DB_ERROR`（「数据库错误（…）」「写入失败（…）」「更新失败（…）」「删除失败（…）」） |

### 6.3 模块划分（index.js 内部函数）

| 模块 | 主要函数 | 职责 |
| --- | --- | --- |
| 常量 | `T`（7 张表名）、`TRADE_ONGOING / TRADE_DONE`、`STEP_DONE / CURRENT / TODO`、`MSG_CREATED / BOOKED / DONE`、`SESSION_DAYS = 30` | 表名与状态枚举集中定义 |
| 工具 | `ok` `fail` `ApiError` `nowText` `newId` `newToken` `parseJsonArray` `hashPassword` `verifyPassword` `checkPhone` `checkName` `checkPassword` | 响应包装、时间文案 `MM-DD HH:mm`、ID 生成、scrypt 哈希与校验（`timingSafeEqual`）、入参校验 |
| 入参 / 出参 | `parseRequest` `reply` `bearerToken` | 解析网关事件（含 base64 body）、统一 JSON 响应、取 Bearer token |
| 查询辅助 | `rowsOf` `firstOf` `mustInsert` `mustUpdate` `mustDelete` `selectIn` | 把 SDK 的 `res.error` 转成 `ApiError`；`selectIn` 在 `in` 不可用时回退逐条 `eq` 查询 |
| 数据映射 | `toAccount` `toListing` `toDemand` `toTrade` `toMessage` | 数据库 snake_case 行 → 前端 camelCase 对象（`listing_id → listingId` 等） |
| 鉴权 | `requireAuth` `createSession` | 校验 token 存在、未过期、账号存在；登录 / 注册时签发 30 天会话 |
| 账号 | `register` `login` `logout` `me` `deleteAccount` `clearAccountData` `nextUid` | 注册（手机号唯一 + 初始化空收藏行 + 自动登录）、登录、退出、注销级联删除、清数据 |
| 商品 | `listListings` `listingDetail` `publishListing` `soldListingIds` `sellerNames` `decorateListings` `withImageUrls` | 商品查询与发布；为每条商品附加 `sold`（由已完成交易推导）与 `sellerName` |
| 求购 | `listDemands` `publishDemand` | 求购列表（附加 `ownerName`）与发布 |
| 交易 | `myTrades` `listTrades` `createTrade` `bookTrade` `completeTrade` `buildMessageRow` `loadMyTrade` | 我买 + 我卖去重列表；发起 / 预约 / 完成交易并按事件写消息；`loadMyTrade` 校验只有买卖双方可操作 |
| 收藏 | `favoriteIds` `listFavorites` `toggleFavorite` | 收藏列表、切换收藏（首次自动插入行） |
| 消息 | `listMessages` `markMessageRead` | 只返回「我参与的交易的」消息；单条 / 全部已读（向 `read_by` 追加当前 uid） |
| 图片 | `uploadImage` | 扩展名与体积校验 → `createSignedUploadUrl` → `uploadToSignedUrl` 签名直传 → `getPublicUrl` |
| 播种 | `SEED_ACCOUNTS` `SEED_LISTINGS` `SEED_TRADES` `SEED_MESSAGES` `ensureSeeded` | 首次调用且账号表无 `U001` 时写入 2 账号 + 2 商品 + 2 交易 + 2 消息（幂等） |
| 分发 | `PUBLIC_ACTIONS` `AUTH_ACTIONS` `exports.main` | 5 个公开 action + 16 个需登录 action 的路由表与统一异常兜底 |

### 6.4 接口清单（21 个 action）

| # | 模块 | action | 登录 | 主要入参 `data` | 成功返回 `data` | 说明 |
| --- | --- | --- | :---: | --- | --- | --- |
| 1 | 账号 | `auth.register` | 公开 | `phone, name, password` | `{ token, account }` | 手机号唯一、密码 ≥ 6 位；写账号 + 空收藏行 + 会话，注册即登录 |
| 2 | 账号 | `auth.login` | 公开 | `phone, password` | `{ token, account }` | 校验 scrypt 哈希，写 `cf_sessions`（30 天） |
| 3 | 账号 | `auth.logout` | 要 | — | `null` | 删除当前 token 的会话 |
| 4 | 账号 | `auth.me` | 要 | — | `{ account }` | 按 token 返回当前账号 |
| 5 | 账号 | `auth.delete` | 要 | — | `null` | **注销账号**：删该账号参与的交易消息、买卖的交易、发布的商品、求购、收藏、会话、账号本身 |
| 6 | 账号 | `auth.clearData` | 要 | — | `null` | **清除当前账号数据**：删商品 / 求购 / 交易（含消息）/ 收藏，保留账号与会话 |
| 7 | 商品 | `listings.list` | 公开 | — | `{ items: [Listing + sold + sellerName] }` | 按 `created_at` 升序返回全部商品（公开广场） |
| 8 | 商品 | `listings.detail` | 公开 | `id` | `{ item }` | 单件商品，不存在返回 `NOT_FOUND` |
| 9 | 商品 | `listings.publish` | 要 | `title, category, price, description?, condition?, campus?, meetupLocation?, images?` | `{ item }` | 标题非空、价格 > 0；`images` 最多取 9 张 URL |
| 10 | 求购 | `demands.list` | 公开 | — | `{ items: [Demand + ownerName] }` | 按 `created_at` 升序 |
| 11 | 求购 | `demands.publish` | 要 | `text, category?, budget?, budgetMin?, condition?, campus?` | `{ item }` | `text` 非空；`budget` 可为 null |
| 12 | 交易 | `trades.list` | 要 | — | `{ items: [Trade] }` | 我买的 + 我卖的，按交易 id 去重 |
| 13 | 交易 | `trades.create` | 要 | `listingId` | `{ item }` | 拦截自己的商品 `OWN_LISTING`、已完成 `ALREADY_SOLD`、已有进行中 `TRADE_ONGOING`；生成四步时间线并写 `created` 消息 |
| 14 | 交易 | `trades.book` | 要 | `tradeId, appointment` | `{ item }` | 仅买卖双方；把 `current` 步骤备注改为「已预约面交：<时间>」；写 `booked` 消息 |
| 15 | 交易 | `trades.complete` | 要 | `tradeId` | `{ item }` | 仅买卖双方；`current` / `todo` 步骤全部置 `done` 并填时间；`status` → `已完成`；写 `done` 消息；已完成时幂等返回 |
| 16 | 收藏 | `favorites.list` | 要 | — | `{ listingIds }` | 无记录返回 `[]` |
| 17 | 收藏 | `favorites.toggle` | 要 | `listingId` | `{ listingIds, favorited }` | 已收藏则取消，未收藏则追加；无记录时自动插入 |
| 18 | 消息 | `messages.list` | 要 | — | `{ items: [{ id, tradeId, kind, title, body, time, read }] }` | 只查我参与的交易的 `cf_messages`，按时间升序 |
| 19 | 消息 | `messages.read` | 要 | `id` | `{ items: [] }` | 把该消息的 `read_by` 追加当前 uid（已读则跳过） |
| 20 | 消息 | `messages.readAll` | 要 | — | `{ items: [] }` | 我的全部未读消息追加当前 uid |
| 21 | 图片 | `upload.image` | 要 | `base64, ext` | `{ fileId, path }` | 仅 `jpg / jpeg / png / webp`、解码后 ≤ 2MB；签名直传 `campus-images` 并返回公网 URL（`fileId`） |

### 6.5 鉴权与会话机制

1. 登录 / 注册成功后 `createSession(uid)` 生成 24 字节随机 token，写入 `cf_sessions(token, uid, expires_at)`，有效期 30 天。
2. 需要登录的 action 进入 `requireAuth(headers)`：从 `Authorization: Bearer <token>` 取 token → 查会话 → 无会话 `TOKEN_INVALID` → 已过期删除会话并返回 `TOKEN_EXPIRED` → 查账号不存在 `ACCOUNT_NOT_FOUND` → 拿到 `ctx = { uid, account, token }`。
3. 退出登录删除当前会话行；`auth.delete` 删除该 uid 的全部会话；`auth.clearData` 保留会话。
4. 账号数据隔离靠 `ctx.uid`：交易、收藏、消息、我的发布都只按当前 token 解析出的 uid 查询；公开的 `listings.list` / `demands.list` 是公共广场，不需要登录。

### 6.6 错误码一览

| 分类 | 错误码 → 提示文案 |
| --- | --- |
| 鉴权 | `UNAUTHORIZED` 请先登录 · `TOKEN_INVALID` 登录已失效，请重新登录 · `TOKEN_EXPIRED` 登录已过期，请重新登录 · `ACCOUNT_NOT_FOUND` 账号不存在 / 该手机号未注册 · `FORBIDDEN` 无权操作这笔交易 |
| 注册 / 登录 | `PHONE_EMPTY` 请填写手机号 · `PHONE_INVALID` 手机格式无效 · `PHONE_TAKEN` 该手机号已注册，去登录 · `NAME_EMPTY` 请填写姓名 · `NAME_TOO_LONG` 姓名不能超过 10 个字 · `PASSWORD_EMPTY` 请填写密码 · `PASSWORD_TOO_SHORT` 密码至少 6 位 · `PASSWORD_WRONG` 密码不正确 |
| 商品 / 求购 | `TITLE_EMPTY` 请填写商品标题 · `PRICE_INVALID` 请填写有效价格 · `TEXT_EMPTY` 请填写想买的商品 · `NOT_FOUND` 商品不存在 / 交易不存在 |
| 交易 | `OWN_LISTING` 这是你发布的商品 · `ALREADY_SOLD` 该商品已交易完成 · `TRADE_ONGOING` 该商品已有进行中的交易 · `APPOINTMENT_EMPTY` 请填写面交时间 · `TRADE_DONE` 该交易已完成 |
| 图片 | `IMAGE_EMPTY` 图片内容为空 · `IMAGE_TYPE_UNSUPPORTED` 仅支持 jpg / png / webp 图片 · `IMAGE_TOO_LARGE` 图片不能超过 2MB · `IMAGE_UPLOAD_FAILED` 图片上传失败：… |
| 系统 | `DB_ERROR` 数据库 / 写入 / 更新 / 删除失败 · `UNKNOWN_ACTION` 未知接口：… · `INTERNAL` 服务器开小差了：… |

### 6.7 关键业务规则

- **不能和自己交易**：`createTrade` 首先判断 `listing.sellerId === ctx.uid` → `OWN_LISTING`「这是你发布的商品」；同一商品同时只允许一笔进行中交易，已完成则 `ALREADY_SOLD`。
- **已售出（sold）的推导**：`cf_listings` 不存 sold 字段；`soldListingIds()` 查 `cf_trades` 中 `status = '已完成'` 的 `listing_id`，`decorateListings` 给商品附加 `sold: true/false` 与 `sellerName`。匹配引擎在端侧过滤 `sold === true` 的商品。
- **消息与未读**：发起交易写 `created`、预约写 `booked`、完成写 `done`；消息按 `trade_id` 关联，只有买卖双方能查到；每条消息的 `read_by` 记录哪些用户读过，所以同一消息对一方已读、对另一方仍可未读。
- **注销 vs 清除数据**：两者都真实删除云端记录且不可恢复；`auth.delete` 额外删除会话与账号行，`auth.clearData` 保留账号和登录态。删除顺序：消息 → 交易（买、卖）→ 商品 → 求购 → 收藏 →（会话）→（账号）。
- **自动播种（ensureSeeded）**：每次调用入口先检查 `cf_accounts` 是否有 `U001`，没有则依次写 2 个演示账号、2 件种子商品（无图）、2 笔交易（T001 进行中、T002 已完成）、2 条消息；单个云函数实例内用 `seeded` 布尔值避免重复查询。初始数据 SQL 在种子的基础上补上了两张云存储图片。
- **图片签名直传**：`uploadImage` 中 `bucket.setHeader('content-type','application/json')` → `createSignedUploadUrl(objectPath)` → `uploadToSignedUploadUrl(..., buf, {contentType})` → `getPublicUrl`。采用“签名直传”是因为 node SDK 的普通 `upload` 会把对象类型 body 序列化成 JSON 文本而非二进制；客户端图片校验由 `tests/CloudFlow.test.ts` 覆盖，整条上传链路由实机发布验收验证（选图 → 上传 → 首页 / 详情显示真图）。
- **对象命名**：`newId(prefix)` = 前缀 + `Date.now()` + `_` + 3 字节随机 hex；`newToken()` = 24 字节随机 hex。

### 6.8 本地开发与部署要点

```powershell
# 修改 cloudfunctions/campus-api 后重新部署（-e 指定环境；--force 覆盖）
tcb fn deploy campus-api --dir cloudfunctions/campus-api --runtime Nodejs18.15 --install-dependency true --force -e woxihuanchibing-d5fi2q3b743afb0f
```

> 注意：**不要删除云函数**——在该环境里删除函数会连带删除网关路由 `/campus`，需要重新绑定；直接 `deploy` 覆盖是安全的。

---

## 七、服务器上的功能

「服务器」即腾讯云 CloudBase 上为该应用部署的全部云端资源，目前均已上线可用：

| 云端资源 | 部署值 | 说明 |
| --- | --- | --- |
| 云环境 | `woxihuanchibing-d5fi2q3b743afb0f`（ap-shanghai，PostgreSQL 模式，体验版） | 数据库 + 云函数 + 存储一体 |
| 云函数 | `campus-api`（Nodejs18.15，`@cloudbase/node-sdk 4.2.1`） | 唯一后端入口，21 个 action |
| HTTP 访问网关 | `https://woxihuanchibing-d5fi2q3b743afb0f-1469510868.ap-shanghai.app.tcloudbase.com/campus` | POST JSON，Bearer token 鉴权；连接超时 8s / 读取超时 12s |
| 云数据库 | 7 张 `cf_` 表 / 47 个字段 | 账号、会话、商品、求购、交易、收藏、消息 |
| 云存储 | 存储桶 `campus-images`（公开读，5MB，png/jpeg/webp） | 2 条 RLS 策略（公开读 + 写入限定该桶） |
| 自动播种 | `ensureSeeded()` | 首次调用时写入演示账号与种子数据 |

**服务器承担的功能**

| # | 功能 | 对应 action | 说明 |
| --- | --- | --- | --- |
| 1 | 账号体系与会话 | `auth.register` `auth.login` `auth.logout` `auth.me` `auth.delete` `auth.clearData` | 注册查重、scrypt 校验、30 天 token、注销级联删除、清除账号数据 |
| 2 | 公开广场数据 | `listings.list` `listings.detail` `demands.list` | 未登录可浏览；返回时附加 `sold`、`sellerName`、`ownerName` |
| 3 | 商品与求购发布 | `listings.publish` `demands.publish` | 参数校验后落库，商品归属当前登录账号 |
| 4 | 交易全流程 | `trades.list` `trades.create` `trades.book` `trades.complete` | 发起 / 预约 / 完成，四步时间线推进，拦截自己商品 / 已售 / 重复进行中 |
| 5 | 交易动态消息 | `messages.list` `messages.read` `messages.readAll` | 按事件生成消息，按账号 `read_by` 计未读 / 已读 |
| 6 | 收藏 | `favorites.list` `favorites.toggle` | 按账号保存收藏的商品 id 数组 |
| 7 | 图片上传 | `upload.image` | 校验类型与大小，签名直传云存储桶并返回公网 URL |

**不在服务器上做的事（有意设计）**

- 智能匹配、口语需求提取、统计计算、离线缓存、搜索筛选都在端侧 `service/*.ets` 纯函数中完成，服务器只存储与返回数据；这样匹配可单测、可离线评估，也不依赖外部 AI API。
- 没有真实短信验证码、学校官方身份认证、真实支付、即时聊天、取消交易 / 退款接口；校园认证页为演示占位（「未认证 · 演示账号 · 非真实学生认证」）。

---

## 八、安装说明

### 8.1 获取代码

```powershell
git clone https://github.com/woaichidabing/campus-flow.git
```

> 仓库当前为私有仓库，需要仓库所有者授权；本文所有相对路径均以仓库根目录 `campus-flow/` 为起点。

### 8.2 方式 A：DevEco Studio 直接运行（推荐给老师 / 评委）

1. 打开 **DevEco Studio 26.0.0.851**，`File → Open` 选择项目根目录（含 `build-profile.json5` 与 `entry/` 的目录）。
2. 等待 Sync 完成（首次会下载 ohpm 依赖）。
3. `File → Project Structure → Signing Configs` 勾选 **Automatically generate signature**（需登录华为账号）。
4. 启动模拟器（如 `Mate 90 Pro`，1280×2832）或连接 HarmonyOS 真机（`hdc list targets` 能看到设备）。
5. 选择模块 `entry`，点击 **Run 'entry'**。应用启动后停留在首页即可看到云端的商品与图片；点「我的 → 去登录 → 点此一键填入」即可用演示账号 `13800138000 / 123456` 登录。
6. 网关地址已写死在 `Api.ets` 的 `API_URL`，无需任何额外配置即可连上现网云环境（需电脑/模拟器能联网）。

### 8.3 方式 B：命令行构建与安装（Windows PowerShell）

本机开发脚本在 `scripts/` 下；其中 `.ps1` 脚本写的是本机 DevEco / 模拟器 / SDK 的绝对路径，**换机器需要按实际安装路径修改脚本开头变量**。

```powershell
# 0）若模拟器未启动：启动 Mate 90 Pro 并等待设备上线（最多 180 秒）
.\scripts\emulator.ps1

# 1）构建 HAP（也可直接 .\scripts\build.ps1）
$node   = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\tools\node\node.exe'
$hvigor = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\tools\hvigor\bin\hvigorw.js'
$env:DEVECO_SDK_HOME = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\sdk'
$env:PATH = "D:\devecostudio-windows-26.0.0.851\DevEco Studio\jbr\bin;C:\Windows\System32;$env:PATH"   # 打包需要 java 与 cmd
& $node $hvigor --mode module -p product=default -p buildMode=debug assembleHap --no-daemon
# 产物：entry\build\default\outputs\default\entry-default-unsigned.hap

# 2）自签 + 安装 + 启动（读设备 UDID → 生成调试 profile → 签名 → hdc install -r → aa start）
.\scripts\deploy.ps1

# 3）截图辅助（可选）
.\scripts\shot.ps1
```

> `scripts\0-emulator.bat`、`1-build.bat`、`2-deploy.bat`、`3-shot.bat` 是对应 PowerShell 脚本的批处理封装。

### 8.4 测试与匹配评估

```powershell
$node = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\tools\node\node.exe'
& $node scripts/unit-test.mjs   # 14 个测试文件、429 条断言，全部通过（纯 Node，无需模拟器）
& $node scripts/eval-match.mjs  # 匹配评估集：20 条需求 × 40 件商品，输出 P@3 / R@5 / top1 / 覆盖率 / 理由违规
```

> `unit-test.mjs` 会把 `entry/.../service` 的纯逻辑与 `tests/*.test.ts` 转译到 `.tmp-unit` 后在 Node 里执行；评估脚本读取 `scripts/eval-data.json`（20 条需求 × 40 件商品），在 `.tmp-eval/summary.json` 写出各选手指标与逐条需求结果；完整分析见本地 `匹配评估报告-v1.md`。

### 8.5 云端部署（修改云函数 / 换环境时）

```powershell
# 1）登录 CloudBase CLI（如尚未登录）
tcb login

# 2）部署云函数（详见 6.8）
tcb fn deploy campus-api --dir cloudfunctions/campus-api --runtime Nodejs18.15 --install-dependency true --force -e woxihuanchibing-d5fi2q3b743afb0f
```

若要在**全新环境**重建云端：按 [九、初始数据](#九初始数据云盘链接) 导入建表语句与初始数据 SQL → 在控制台创建存储桶 `campus-images` 并配置 5.3 的两条 RLS 策略 → 修改 `Api.ets` 中的 `API_URL` 为新环境的网关地址 → 部署 `campus-api`。

### 8.6 推荐体验路径（约 3 分钟）

1. **未登录浏览**：打开首页看到云端商品与图片；切「分类」按品类筛选；搜索关键词；点卡片进详情看大图。此时点收藏 / 立即联系 / 发布会提示「请先登录」。
2. **登录**：底部「我的」→「去登录」→「点此一键填入」→ 登录，个人中心显示昵称、手机号与发布 / 收藏 / 交易统计。
3. **发布闲置（含图片上云）**：底部中间「+」→ 添加图片（相册选图）→ 填标题、分类、成色、价格 → 发布：按钮显示「上传图片 1/1…」→「发布中…」→ Toast「发布成功」→ 首页出现带图新卡片。
4. **求购 → 智能匹配**：首页「求购专区」→ 输入口语需求（如「想买个能调光的宿舍台灯，预算 50 以内，九成新以上」）→ 自动识别品类（生活用品）与预算 → 发布后跳转匹配结果页：匹配度圆环、逐条理由、「换一批」、进详情。
5. **交易**：商品详情点「立即联系」→ 生成进行中交易并进入交易管理 → 「预约面交」填时间（预填常用面交地点）→「确认交易完成」→ 时间线更新，对方账号收到消息。
6. **消息**：底部「消息」→ 未读角标 / 红点 → 点一条变已读并跳交易页 → 返回后红点消失、角标减一；「全部已读」清空未读。
7. **个人中心与设置**：我的发布、收藏、地址管理、校园信息、数据统计、设置（退出登录 / 注销账号 / 清除当前账号数据；后两项为破坏性操作，演示慎点）。

---

## 九、初始数据（云盘链接）

初始数据文件已上传至**飞书云盘**（文件夹「校园闲置资源智能流转平台-初始数据」），其中的压缩包已设置为「互联网上获得链接的任何人可阅读」，老师可直接点击下载：

> **云盘链接（压缩包，含全部 3 个文件）：** <https://my.feishu.cn/file/L6bpbhaIfoh7VSxJBbJcBldhneb>
>
> 压缩包文件名：`校园闲置资源智能流转平台-初始数据.zip`

云盘文件夹内同时保留了 3 个可单独预览 / 下载的文件：

| 云盘文件 | 仓库内对应路径 | 内容 |
| --- | --- | --- |
| `01-建表语句.sql` | `docs/initial-data/01-建表语句.sql` | 7 张业务表的 `CREATE TABLE IF NOT EXISTS` 建表语句 |
| `02-初始数据.sql` | `docs/initial-data/02-初始数据.sql` | 2 个演示账号、2 件种子商品（带云存储图片）、2 笔种子交易、2 条种子消息 |
| `03-初始数据说明.md` | `docs/initial-data/03-初始数据说明.md` | 文件清单、数据内容、导入步骤与环境配置说明 |

**初始数据内容摘要**

| 类型 | 关键数据 |
| --- | --- |
| 演示账号（2） | `U001` 13800138000 校园小达人（密码 123456）；`U002` 13900139000 耳机发烧友（密码 123456）；密码以加盐 scrypt 哈希保存 |
| 种子商品（2） | `L001` 联想笔记本 ¥1800 95新 电子产品（U001 发布，带云存储图片）；`L002` 索尼耳机 ¥599 9成新 电子产品（U002 发布，带云存储图片） |
| 种子交易（2） | `T001` 联想笔记本 · 进行中（U002 买，U001 卖）；`T002` 索尼耳机 · 已完成（U001 买，U002 卖） |
| 种子消息（2） | `MT001` 交易已发起（关联 T001）；`MT002` 交易已完成（关联 T002） |
| 其余表 | `cf_sessions` / `cf_demands` / `cf_favorites` 初始为空，注册、登录、发布求购、首次收藏时由云函数写入 |

**如何导入（CloudBase 控制台 → 数据库 → SQL 编辑器）**

1. 逐条执行 `01-建表语句.sql` 的 7 条 `CREATE TABLE IF NOT EXISTS`；
2. 逐条执行 `02-初始数据.sql` 的 8 条 `INSERT`（均带 `ON CONFLICT DO NOTHING`，重复执行不会覆盖已有数据；已在本机对现网库逐条试跑，全部成功且未改动已有数据）；
3. 按 5.3 在控制台创建存储桶 `campus-images` 并配置两条 RLS 策略；
4. 部署云函数 `campus-api` 后即可运行；云函数首次被调用时也会自动幂等播种账号 / 商品 / 交易 / 消息（图片地址需按新环境替换）。

> 说明：`docs/initial-data/` 中的 SQL 与说明同时保存在代码仓库与云盘；现网环境因开发走查另有少量测试记录（如测试账号 `U003`「测试同学」、商品「宿舍小台灯」），初始数据文件为干净初始态。

---

## 十、匹配引擎与测试质量

### 10.1 匹配引擎（`service/Match.ets`）

**硬过滤（门票）**：商品在售且未被交易完成（`sold !== true`）→ 非本人发布（`sellerId !== 需求 ownerId`，缺省用当前登录 uid 兜底）→ 品类一致 → 预算下限 ≤ 价格 ≤ 预算上限 → 需求提取到关键词但商品零命中则排除。

**五维加权（总分 0–100，权重沿用 05 文档初稿，未调参）**

| 维度 | 权重 | 规则 |
| --- | --- | --- |
| 类别 | 35 | 品类一致得满分（硬门） |
| 价格 | 25 | 预算内余量越大分越高（`0.6 + 0.4 × 剩余比例`）；未设预算不扣分 |
| 关键词 | 20 | 需求词命中比例（含同义词词典） |
| 成色 | 10 | 达到要求满分，每低一档扣 25%；未要求不扣分 |
| 校区 | 10 | 同校区满分，跨校区 0.2 倍不排除；未指定不扣分 |

同分排序：发布时间新者优先，再按 id 稳定排序。每条结果附带可核对的理由文本。

### 10.2 测试与评估现状

- **单元测试**：14 个文件、**429 条断言全绿**（Storage / Query / TradeFlow / MessageFlow / Bootstrap / CampusFlow / ShareFlow / PublishFlow / Stats / Match / Extract / CloudFlow / Session / LocalStoreReplace）。
- **匹配评估**（`scripts/eval-match.mjs`，20 条求购 × 40 件商品人工标注考卷）：

| 选手 | P@3 | R@5 | top1 | 覆盖率 | 理由违规 |
| --- | --- | --- | --- | --- | --- |
| 基线（过滤后价格升序） | 0.075 | 0.417 | 0.000 | 1.000 | — |
| 关键词规则 | 0.475 | 1.000 | 1.000 | 1.000 | — |
| 完整评分 v2（当前引擎） | **0.975** | **1.000** | **1.000** | **1.000** | **0** |

- **构建**：`BUILD SUCCESSFUL`；ArkTS 编译无 ERROR。
- **实机走查（模拟器 Mate 90 Pro）**：未登录浏览 → 登录（一键填入）→ 收藏 → 发布闲置（相册选图 + 上传云存储 + 首页 / 详情显示真图）→ 求购发布 → 匹配结果 → 立即联系（新建交易）→ 预约面交 → 确认交易完成 → 消息单条已读 / 全部已读 → 退出登录 → 注册新账号（个人中心 0/0/0，验证账号数据隔离）。
- **尚未实机点验**：断网离线只读、注销账号、清除当前账号数据——逻辑已实现，但属于破坏性或需切换网络的操作，演示时建议避开或提前单独确认。
- **审查**：每个功能改动后做 Standards + Spec 两轴代码审查，并做四维度评估（技术验收 / 体验验收 / 质量验收 / 价值验收）。

---

## 十一、关键口径与设计约定

- **未登录可浏览，写操作要登录**：商品与求购列表是公开「广场」；收藏、发布、立即联系、消息、交易、我的发布等要求登录；退出登录后个人中心归零、私有缓存清空，**公开商品仍在是有意设计**。
- **不能自己和自己交易**：首页 / 分类仍能看到自己发布的商品（广场逻辑），但详情页点「立即联系」会提示「这是你发布的商品」，云端 `createTrade` 也返回 `OWN_LISTING` 拦截。
- **智能匹配不推荐自己**：匹配硬过滤排除 `sellerId === 需求发布者` 与已交易完成（`sold: true`）的商品。
- **账号数据隔离**：收藏、交易、消息按 token 解析出的 uid 从云端读取；校区与常用面交地点在本地按 `键_uid` 分开存；退出登录时清空收藏 / 交易 / 消息缓存。
- **演示账号标注**：界面多处标注「演示账号 · 非真实学生认证」，不冒充真实学生身份认证。
- **断网只读**：请求失败进入 `offline` 状态，页面读本地缓存、顶部提示并禁止写操作。
- **图片上传链路**：选图 → 读取字节校验（jpg / png / webp，≤ 2MB）→ base64 调 `upload.image` → 云函数校验解码后签名直传存储桶 → 返回公网 URL → 全部上传成功后才 `listings.publish` 落库。
- **工程约定**：每个功能先写纯函数单测（TDD 先红后绿）→ 实现 → 手工 / 实机验证 → 中文 Conventional Commits 提交（`feat / fix / test / ...` 带 scope）；`REVIEW.md` 记录每个功能的问题、方案、验证与提交号（本地文档，不入库）。

---

## 十二、已知限制与设计文档

**图片与存储**

- 只接受 jpg / png / webp，超过 **2MB 直接拒传不压缩**。
- 选图统一另存为 `.jpg`，若源图是 PNG / HEIC，实际字节与 contentType 可能不一致。
- 图片上传成功但随后发布失败会留下孤儿图（未做清理任务）。
- 云存储桶 `campus-images` 的 INSERT 策略对匿名开放（仅该桶 5MB 图片白名单），属于演示环境简化。

**功能边界**

- 没有真实 AI API 接入、短信验证码、学校官方身份认证、学校数据接口、真实支付、即时聊天、取消交易 / 退款。
- 数据统计页目前展示交易总量、环保减排、交易趋势、热门品类，发布数 / 求购数未纳入。
- 「注销账号」「清除当前账号数据」会**真实删除云端数据且不可恢复**，演示时慎点。
- 从「设置页 → 去登录 → 点去注册」的导航边角曾发现 Toast「请先登录」且停留在登录页的问题（从「个人中心 → 去登录 → 去注册」正常）；尚未修复。

**匹配评估**

- 评估集仅 20 需求 × 40 商品，且同义词典与考卷同源，存在「背答案」风险；计划扩到 100 × 200 作复试卷。
- 已知失分点 D19：「书包和笔记本都要」时，纸质笔记本命中「笔记本」一词排到第 2（半命中未区分核心词与次要词），P@3 = 0.5。

**运行环境**

- 云环境为个人体验版（有效期至 2027-05），网关地址硬编码在 `Api.ets`；换环境需同时改 `API_URL` 并重新部署云函数。
- `scripts/` 下的 `.ps1` 脚本含本机绝对路径（DevEco、模拟器、SDK 路径），换机器需要按实际路径修改；最省事的方式是用 DevEco Studio 直接 Run。
- 模拟器验证分辨率 1280×2832；真机其他分辨率未逐一适配验证。
- 现网环境保留了开发 / 走查期间产生的少量测试记录（如测试账号 `U003`「测试同学」、商品「宿舍小台灯」等）；`docs/initial-data/` 为干净的初始态。

**本地设计文档（不随仓库提交，供查阅）**

| 文档 | 内容 |
| --- | --- |
| `01-项目概述.md` | 项目目标、核心特色（双向供需 + 理由解释）、阶段定位 |
| `02-第一阶段功能范围.md` | 功能清单、暂不纳入项、初版实现原则 |
| `03-页面结构与导航.md` | 页面清单与跳转关系初稿 |
| `04-核心数据结构初稿.md` | 商品 / 需求 / 交易 / 消息等字段口径 |
| `05-匹配算法设计.md` | 五维权重与评分规则来源 |
| `06-自然语言需求提取.md` | 口语需求 → 结构化字段（品类 / 预算等） |
| `07-三周开发计划.md` | 开发节奏安排 |
| `08-技术方案与边界.md` | HarmonyOS / ArkTS / ArkUI 选型，认证与地点边界，风险限制 |
| `09-测试与验证计划.md` | 功能测试项、匹配评估指标、边界用例 |
| `10-UI设计基准.md` | 视觉基准（配色、圆角、字号、10 屏示意） |
| `匹配评估报告-v1.md` | 匹配引擎考卷、三选手成绩、v2 改进与残留 |
| `REVIEW.md` | 逐功能的问题 / 根因 / 方案 / 验证 / 提交号记录 |