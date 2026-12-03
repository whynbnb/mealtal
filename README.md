# 钢与铁 · Mealtal

> Meal + Metal。给吃饭这件事做一本钢铁质感的本地账本。

记录菜谱、店铺与用餐的跨平台 Flutter 应用。店铺是唯一的数据源，外卖和堂食都挂在同一家店下；一顿饭就是「一家店 + 几道菜」的组合。所有数据存在本机 SQLite 里，图片复制进应用数据目录，不联网、不上传。

- 主要平台：Android · macOS · Windows
- 次要平台：iOS · Linux
- 不支持 Web（刻意不支持，数据只留在本地）

## 功能

### 菜谱
- 菜谱包含封面、简介、时长、份量、评分、标签
- **材料**：任意多条，每条可写名称、用量、说明，并可单独配图
- **步骤**：任意多条，可增删、上移下移；每一步可写标题、说明、预计分钟数，并可单独配图
- 列表支持关键词搜索（菜名 / 材料 / 标签）、标签筛选、按最近更新 / 评分 / 时长排序

### 店铺（外卖与小店共用一套数据）
- 一家店可以设置成 **只做外卖 / 只做堂食 / 两者都做**
- 记录店名、类型、地址、电话、评分、备注、多张照片
- **菜单**：任意多道菜，每道可写名称、价格、备注、配图
- 支持按渠道（外卖 / 堂食）、分类、收藏筛选
- 店铺详情里直接看到「在这吃过」的历史，并可以一键「记一顿」

### 用餐
- 一顿饭 = 选一家店 → 在菜单里点数量（或加菜单外的菜）→ 金额自动合计
- 记录渠道（外卖 / 堂食）、平台（美团 / 饿了么 / 其他）、评分、日期、备注、小票照片
- 外卖和堂食记在同一本账里，按月分组，自动汇总当月顿数与花销
- 删除店铺会连带删除它的用餐记录（有二次确认并提示条数）

### 其他
- 总览页统计：菜谱 / 店铺 / 用餐、本月花销、平均评分，以及「随机决定吃什么」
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
Recipe ── Ingredient[]
       └─ RecipeStep[]

Shop ── ShopDish[]            // 菜单，一份数据
  │   delivery / dineIn      // 外卖、堂食或都做
  └─ Meal[]  (通过 shopId)

Meal ── MealItem[]            // 这一顿点了哪几道、数量与单价快照
```

- 每条记录都在 SQLite 里存 JSON（`data` 列），同时保留 `created_at` / `updated_at` / `eaten_at` / `shop_id` 便于排序与级联。
- 用餐记录里保存了菜名与价格的**快照**，之后改菜单不会篡改历史。
- 数据库版本 2 会把旧版的 `takeouts` 表自动迁移成「店铺 + 用餐」：同名店合并，平台为美团/饿了么的记为外卖，其余记为堂食。

## 目录结构

```
lib/
  main.dart                 启动：初始化图片目录 → 打开/迁移数据库 → 载入状态
  app.dart                  MaterialApp / 主题 / 中文本地化
  theme/steel_theme.dart    配色与字体层级（钢板 + 熔铁橙）
  data/
    models.dart             Recipe / Ingredient / RecipeStep / Shop / ShopDish / Meal / MealItem
    db.dart                 SQLite 打开、建表与 v1→v2 迁移
    repository.dart         数据访问（JSON + 关联列）
    image_store.dart        图片落盘与解析
  state/app_state.dart      全局状态、统计、导出
  util/format.dart          日期 / 金额格式化
  ui/
    shell.dart              侧栏 / 底部导航 / 网格背景
    widgets/                钢板上按钮、输入框、卡片、图片
    pages/                  总览 / 菜谱 / 店铺 / 用餐 / 设置 + 编辑与详情页
test/
  widget_test.dart          模型 JSON 往返、店铺渠道、用餐组合
  migration_test.dart       v1 外卖 → v2 店铺 + 用餐
  app_smoke_test.dart       宽屏 & 窄屏全页面渲染（含店铺详情、用餐编辑器）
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

`app_smoke_test.dart` 会建一个内存数据库、灌入示例数据，然后在
1280×900 与 420×900 两种尺寸下渲染所有主页面，并打开菜谱详情、
店铺详情、店铺里的「记一顿」和已有用餐记录的编辑器，用于捕获布局溢出。

## 说明

- 本机已内置一份示例数据（3 道菜谱 / 若干店铺与用餐记录），可在「设置 → 清空数据」里一次性清掉。
- Linux 上 `file_picker` 依赖系统对话框，需要安装 `zenity` 或 `kdialog`；否则只能手动把图片拷进 `media/` 目录。
- macOS 开启了 App Sandbox，已加入 `com.apple.security.files.user-selected.read-write`，因此选图无需额外授权。
- Web 端未启用：`sqflite` / `dart:io` 均为本地文件方案，且需求明确不需要 Web。
