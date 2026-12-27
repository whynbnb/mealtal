# 开发与测试

[English](../en/development.md) | 简体中文

[← 返回 README](../../README.zh-CN.md)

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

## 测试

```bash
flutter analyze
flutter test
```

`app_smoke_test.dart` 会建一个内存数据库、灌入示例数据（含一个共享菜单 + 门店改价的品牌），然后在 1280×900 与 420×900 两种尺寸下渲染所有主页面，并打开菜谱详情、品牌详情、以品牌开新店、品牌选择弹窗、店铺详情里的「记一顿」、同类店铺推荐、歇业店铺的提示与筛选，以及已有用餐记录的编辑器。测试同时覆盖手机布局、启动加载页、底栏导航设置和 320 宽溢出检查。

性能回归测试覆盖 500 顿用餐 / 180 道菜谱等大数据量下的统计与图片扫描。

## 说明

- 本机已内置一份示例数据（菜谱、店铺、用餐，以及 KFC 品牌演示共享菜单/门店改价），可在「设置 → 清空数据」里一次性清掉。
- Linux 上 `file_picker` 依赖系统对话框，需要安装 `zenity` 或 `kdialog`；否则只能手动把图片拷进 `media/` 目录。
- macOS 开启了 App Sandbox，已加入 `com.apple.security.files.user-selected.read-write`，因此选图无需额外授权。
- Web 端未启用：`sqflite` / `dart:io` 均为本地文件方案，且需求明确不需要 Web。
- 界面新增中文 literal 后必须同步 `lib/l10n/en.dart`，否则 `test/i18n_coverage_test.dart` 会失败。
