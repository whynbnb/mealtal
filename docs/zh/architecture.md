# 架构与数据

[English](../en/architecture.md) | 简体中文

[← 返回 README](../../README.zh-CN.md)

## 技术栈

| 层 | 选型 |
| --- | --- |
| UI | Flutter 3.50 / `material_ui`（Flutter 3.47+ 起 Material 从 SDK 拆出） |
| 状态 | `provider` + `ChangeNotifier` |
| 存储 | SQLite（移动端 `sqflite`，桌面端 `sqflite_common_ffi`），每条记录以 JSON 存在 `data` 列 |
| 图片 | 选中的文件复制进应用数据目录，只存文件名 |
| 文件选择 | `file_picker`（支持 Android / iOS / macOS / Windows / Linux） |
| 图标 | `flutter_launcher_icons` |

## 数据模型

```text
PriceInfo ── mode               // fixed 静态 / ranged 动态范围
          ├── value            // 静态价格
          └── min / max / typical  // 动态范围与典型值

Brand ── tags[]                 // 品牌标签，门店继承
     └── BrandDish[]            // 共享菜单 + 默认价
  └── Shop[]  (brandId)

Recipe ── price                 // 这道菜的价格（静态 / 动态）
Shop ── price                   // 这一顿的参考价（静态 / 动态）
     ├── closed                // 已歇业：保留数据，退出推荐与新建用餐
     ├── tags[]                 // 自由标签，参与筛选与随机
     ├── priceOverrides{}       // 品牌菜品 → 本店价（没有 = 跟随品牌）
     ├── ShopDish[]             // 店铺特有菜品
     └── Meal[]  (shopId)

Meal ── tags[]                  // 用餐标签，用于筛选与统计
     └── MealItem[]             // 菜名 / 单价 / 数量快照

ShoppingList ── ShoppingItem[]  // 名称 / 用量 / 备注 / 来源 / 是否已买
prefs ── avoidDays              // 随机避重天数
```

- 每家店实际可点的菜单由 `buildMenu(shop, brand)` 计算：品牌菜品用「本店价 ?? 品牌价」，再拼上店铺特有菜品。
- 「同类店铺」不发散存储：按 `Shop.category`（为空时用品牌分类）实时筛选同分类店铺，按评分、最近更新排序，取前 6 家。
- 用餐记录里保存了菜名与价格的**快照**，之后改菜单或改品牌价都不会篡改历史。
- 每条记录都在 SQLite 里存 JSON（`data` 列），同时保留 `created_at` / `updated_at` / `eaten_at` / `shop_id` 便于排序与级联。
- 数据库只有当前这一版表结构（recipes / shops / meals / brands），首次启动直接建表；v0.1 不做数据库迁移逻辑。

## 目录结构

```text
lib/
  main.dart                 启动：初始化图片目录 → 打开数据库 → 载入状态
  app.dart                  MaterialApp / 主题 / 本地化 / 加载页
  app_info.dart             名称、版本号（与 pubspec 对齐）、许可证标识
  theme/steel_theme.dart    配色与字体层级（钢板 + 熔铁橙）
  data/
    models.dart             Recipe / Brand / Shop / Meal 及 buildMenu
    db.dart                 SQLite 打开、建表与索引
    repository.dart         数据访问（JSON + 关联列）与事务
    image_store.dart        图片落盘与解析
  state/app_state.dart      全局状态、标签聚合、统计缓存、导出、删品牌时的菜单落地
  state/dice.dart           随机决定：模式、预算、标签、避重、常点菜、凑单逻辑
  state/timer_service.dart  全局步骤计时器
  l10n/                     中英文文案、短语与模板翻译
  util/format.dart          日期 / 金额格式化
  util/snapshot.dart        把画面保存成 PNG
  ui/
    layout.dart             手机断点与页面留白
    shell.dart              侧栏 / 底部导航 / 网格背景 / 更多面板
    widgets/                钢板上按钮、输入框、卡片、图片、价格编辑器
    pages/                  总览 / 菜谱 / 品牌 / 店铺 / 用餐 / 统计 / 设置
                            + 购物清单 / 随机决定 / 计时器 / 日历 / 回收站 / 图片清理
                            + 各自的编辑页与详情页
test/
  widget_test.dart          模型往返、店铺/品牌标签、门店渠道、品牌覆盖价、用餐组合
  dice_test.dart            随机标签过滤、预算上限与回退、避重、常点菜优先、避免重复
  features_test.dart        购物清单、导入合并/覆盖、统计汇总、缓存失效
  app_smoke_test.dart       宽屏/窄屏全页面渲染、手机布局、启动加载页、320 宽布局
```

## 本机数据与存储

应用数据（数据库 + 图片）位于系统给应用的 Application Support 目录：

| 平台 | 位置 |
| --- | --- |
| macOS | `~/Library/Containers/me.whynbnb.mealtal/Data/Library/Application Support/me.whynbnb.mealtal/` |
| iOS | App 沙盒 `Library/Application Support/me.whynbnb.mealtal/` |
| Android | App 私有目录 `files/`（即 `getApplicationSupportDirectory()`） |
| Windows | `%APPDATA%` 下的应用目录 |
| Linux | `~/.local/share/` 下的应用目录 |

- `data/mealtal.db` — 数据库
- `media/` — 所有图片

设置页会直接显示当前设备的真实路径，并可一键复制。迁移设备时，把这两个目录一起拷走即可。也可以在设置页「导出全部数据」拿到 JSON。

## 性能设计

- 启动先把界面挂起来显示加载页，再异步读取数据。
- 统计、标签、图片引用、重复检测等查询按 key 缓存，任何数据变更时统一失效。
- 图片按实际显示尺寸解码并限制最大 1600 px，列表缩略图不按原图分辨率占内存。
- 用餐日期、店铺关联、回收站、随机历史等常用查询有索引；清空数据与回收站裁剪使用事务。
- 图片清理页异步扫描目录和文件大小。
