# 钢与铁 · Mealtal

> Meal + Metal。给吃饭这件事做一本钢铁质感的本地账本。

记录菜谱、品牌、店铺与用餐的跨平台 Flutter 应用。连锁品牌维护一份共享菜单和默认价，各门店只覆盖不同的价格、再补几道特有菜；一顿饭就是「一家店 + 几道菜」。所有数据存在本机 SQLite 里，图片复制进应用数据目录，不联网、不上传。

- 主要平台：Android · macOS · Windows
- 次要平台：iOS · Linux
- 不支持 Web（刻意不支持，数据只留在本地）

## 功能

### 菜谱
- 菜谱包含封面、简介、时长、份量、评分、标签
- **材料**：任意多条，每条可写名称、用量、说明，并可单独配图
- **步骤**：任意多条，可增删、上移下移；每一步可写标题、说明、预计分钟数，并可单独配图
- 列表支持关键词搜索（菜名 / 材料 / 标签）、标签筛选、按最近更新 / 评分 / 时长排序
- 材料可一键并入购物清单；步骤上的分钟数点一下就能开倒计时，到点弹窗提醒
- 菜谱详情可以「存图」，把当前画面保存成 PNG

### 品牌（连锁）
- 一个品牌 = 一份**共享菜单** + 每个单品的**默认价**
- 品牌可以打标签（如「快餐」「自助餐」），旗下门店会一起继承
- 品牌详情能看到旗下所有门店，一键以该品牌新建门店
- 改默认价会影响所有「没有单独定价」的门店
- 删除品牌时，把共享菜单按各店当前价格复制成自有菜单，门店变回独立店铺，菜品不丢

### 店铺
- 一家店可以设置成 **只做外卖 / 只做堂食 / 两者都做**
- 可挂到某个品牌下：
  - 共享菜单直接继承品牌，**每个单品都能填「本店价」**；留空则跟随品牌默认价
  - 除共享菜单外，还能加任意多道**店铺特有菜品**
- 记录店名、类型、标签、地址、电话、评分、备注、多张照片
- 标签可以写「自助餐」「深夜营业」「适合聚餐」这类自由词；店铺继承品牌标签，分类本身也算标签
- 支持按渠道（外卖 / 堂食）、分类、标签、收藏筛选，搜索也会匹配标签
- 店铺详情里能看到「品牌共享菜单 / 本店特色」两段，并标出哪些是本店改过价的
- 详情页可直接「记一顿」，并展示「在这吃过」的历史
- **同类店铺**：详情页底部按「类型」互相推荐，比如 KFC 会列出同分类的麦当劳、汉堡王；
  没填类型的店铺会退回品牌分类
- **歇业**：可以标记店铺已关闭。歇业店默认不出现在列表里（列表顶部有「含歇业」筛选），
  不参与同类推荐，也不能再记新的用餐；历史和菜单都保留，详情页可一键「重新营业」

### 用餐
- 一顿饭 = 选一家店 → 在菜单里点数量（菜单来自品牌共享 + 店铺特有，也可临时加菜单外的菜）→ 金额自动合计
- 记录渠道（外卖 / 堂食）、平台（美团 / 饿了么 / 其他）、评分、日期、备注、标签、小票照片
- 标签可自由填写（如「加班餐」「聚餐」），用餐页按标签筛选，统计页按标签汇总花销
- 外卖和堂食记在同一本账里，按月分组，自动汇总当月顿数与花销
- 删除店铺会连带删除它的用餐记录（有二次确认并提示条数）

### 今天吃什么（随机）
- 模式可多选，用来限定候选范围；「随缘 · 帮我决定方式」先从勾选的模式里随机一个方式，
  再点「摇一次」摇具体内容（不定方式时，「摇一次」也会自己先随机一个方式）
- **外卖 / 下馆子** 会摇出一家店和 1~3 道菜，**做饭** 会摇出一道菜谱
- 可设置「N 天内不重复」，随机时避开最近吃过的店和菜；候选全被过滤掉会自动放宽
- 店铺详情显示「你常点的」菜品，随机凑单也会优先这些菜
- **价格目标**：填一个预算（或点 ¥15 / ¥25 / ¥35 / ¥50 / ¥80），外卖和下馆子会在预算内
  尽量贴近目标凑单；实在不够会退回最便宜的一道并标出超了多少
- **标签随机**：可多选标签，命中任一即可，比如只摇「自助餐」；标签来源包含菜谱标签、
  店铺标签、店铺分类和品牌继承的标签
- 结果能直接「记一顿」，把摇到的店、菜和渠道带进用餐编辑器
- 再摇一次会尽量避开上一次的结果
- 摇的过程中只显示进度，等结果确定后一次性展示，避免不同图片高度导致闪烁

### 购物清单
- 从菜谱详情一键把材料带进来，同名且同来源的材料不会重复添加
- 手动加项、勾选「已买」、删除、清空已买；待买和已买分开显示

### 统计
- 独立导航页：本月花销、平均每顿、平均评分、店铺花销排行
- 最近 6 个月的趋势（花销 / 顿数 / 每顿均价）、外卖与堂食占比、用餐标签花销

### 备份与恢复
- 导出全部数据为 JSON（含购物清单与设置）
- 导入时可以选择「覆盖」或「合并」；导入前会在数据目录静默留一份 `auto-backup.json` 兜底
- 导入前会校验 `app` 标记，格式不对直接拒绝

### 其他
- 总览页统计：菜谱 / 品牌 / 店铺 / 用餐、本月花销、平均评分，以及「今天吃什么」入口
- 导出全部数据为 JSON（含图片文件名索引）
- 一键清空本机数据（二次确认，含图片）
- 响应式布局：宽屏左侧导航栏，窄屏底部导航栏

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

```
Brand ── tags[]                 // 品牌标签，门店继承
     └── BrandDish[]            // 共享菜单 + 默认价
  └── Shop[]  (brandId)

Shop ── closed                  // 已歇业：保留数据，退出推荐与新建用餐
     ├── tags[]                 // 自由标签，参与筛选与随机
     ├── priceOverrides{}       // 品牌菜品 → 本店价（没有 = 跟随品牌）
     ├── ShopDish[]             // 店铺特有菜品
     └── Meal[]  (shopId)

Meal ── tags[]                  // 用餐标签，用于筛选与统计
     └── MealItem[]             // 菜名 / 单价 / 数量快照

ShoppingList ── ShoppingItem[]  // 名称 / 用量 / 备注 / 来源 / 是否已买
prefs ── avoidDays              // 随机避重天数
```

- 每家店实际可点的菜单由 `buildMenu(shop, brand)` 计算：
  品牌菜品用「本店价 ?? 品牌价」，再拼上店铺特有菜品。
- 「同类店铺」不发散存储：按 `Shop.category`（为空时用品牌分类）实时筛选同分类店铺，
  按评分、最近更新排序，取前 6 家。
- 用餐记录里保存了菜名与价格的**快照**，之后改菜单或改品牌价都不会篡改历史。
- 每条记录都在 SQLite 里存 JSON（`data` 列），同时保留 `created_at` / `updated_at` / `eaten_at` / `shop_id` 便于排序与级联。
- 数据库只有当前这一版表结构（recipes / shops / meals / brands），首次启动直接建表。

## 目录结构

```
lib/
  main.dart                 启动：初始化图片目录 → 打开数据库 → 载入状态
  app.dart                  MaterialApp / 主题 / 中文本地化
  app_info.dart             名称、版本号（与 pubspec 对齐）
  theme/steel_theme.dart    配色与字体层级（钢板 + 熔铁橙）
  data/
    models.dart             Recipe / Brand / Shop / Meal 及 buildMenu
    db.dart                 SQLite 打开与建表
    repository.dart         数据访问（JSON + 关联列）
    image_store.dart        图片落盘与解析
  state/app_state.dart      全局状态、标签聚合、统计、导出、删品牌时的菜单落地
  state/dice.dart           随机决定：模式、预算、标签、避重、常点菜、凑单逻辑
  util/format.dart          日期 / 金额格式化
  util/snapshot.dart        把画面保存成 PNG
  ui/
    shell.dart              侧栏 / 底部导航 / 网格背景
    widgets/                钢板上按钮、输入框、卡片、图片
    pages/                  总览 / 菜谱 / 品牌 / 店铺 / 用餐 / 统计 / 设置
                            + 购物清单 / 随机决定 / 计时器
                            + 各自的编辑页与详情页
test/
  widget_test.dart          模型往返、店铺/品牌标签、门店渠道、品牌覆盖价、用餐组合
  dice_test.dart            随机标签过滤、预算上限与回退、避重、常点菜优先、避免重复
  features_test.dart        购物清单、导入合并/覆盖、统计汇总
  app_smoke_test.dart       宽屏/窄屏全页面渲染（详情、购物清单、计时器、记一顿、随机页）
```

## 运行

```bash
flutter pub get

flutter run -d macos      # macOS
flutter run -d windows    # Windows
flutter run -d linux      # Linux
flutter run -d android    # Android（需连接设备或模拟器）
flutter run -d ios        # iOS
```

## 打包

```bash
flutter build apk --release          # Android
flutter build macos --release        # macOS
flutter build windows --release      # Windows
flutter build ios --release          # iOS（需签名）
flutter build linux --release        # Linux
```

产物位置：`build/<platform>/...`。

## 数据位置

应用数据（数据库 + 图片）位于系统给应用的 Application Support 目录：

| 平台 | 位置 |
| --- | --- |
| macOS | `~/Library/Containers/me.whynbnb.mealtal/Data/Library/Application Support/me.whynbnb.mealtal/` |
| iOS | App 沙盒 `Library/Application Support/me.whynbnb.mealtal/` |
| Android | App 私有目录 `files/`（即 `getApplicationSupportDirectory()`） |
| Windows | `%APPDATA%` 下的应用目录 |
| Linux | `~/.local/share/` 下的应用目录 |

设置页会直接显示当前设备的真实路径，并可一键复制。

- `data/mealtal.db` — 数据库
- `media/` — 所有图片

迁移设备时，把这两个目录一起拷走即可。也可以在设置页「导出全部数据」拿到 JSON。

## 测试

```bash
flutter analyze
flutter test
```

`app_smoke_test.dart` 会建一个内存数据库、灌入示例数据（含一个共享菜单 + 门店改价的品牌），
然后在 1280×900 与 420×900 两种尺寸下渲染所有主页面，并打开菜谱详情、品牌详情、
以品牌开新店、品牌选择弹窗、店铺详情里的「记一顿」、同类店铺推荐、歇业店铺的提示与筛选，
以及已有用餐记录的编辑器。

## 说明

- 本机已内置一份示例数据（菜谱、店铺、用餐，以及 KFC 品牌演示共享菜单/门店改价），
  可在「设置 → 清空数据」里一次性清掉。
- Linux 上 `file_picker` 依赖系统对话框，需要安装 `zenity` 或 `kdialog`；否则只能手动把图片拷进 `media/` 目录。
- macOS 开启了 App Sandbox，已加入 `com.apple.security.files.user-selected.read-write`，因此选图无需额外授权。
- Web 端未启用：`sqflite` / `dart:io` 均为本地文件方案，且需求明确不需要 Web。
