<p><img src="assets/icon/icon.png" alt="钢与铁图标" width="96" height="96" /></p>

# 钢与铁 · Mealtal

[English](README.md) | 简体中文

> Vibe Coding而成（DeepSeek V4.1 Flash 1214 / OpenCode / HITL）

> Meal + Metal。给吃饭这件事做一本钢铁质感的本地账本。

钢与铁是一款跨平台 Flutter 应用，用来记录菜谱、连锁品牌、店铺、用餐和购物清单，也能决定今天吃什么。品牌维护一份共享菜单和默认价，各门店只覆盖不同的价格、再补几道特有菜。所有数据都存在本机 SQLite 与图片文件中——不需要账号，不联网，不上传。

- 主要平台：Android · macOS · Windows
- 次要平台：iOS · Linux
- 不支持 Web（刻意不支持，数据只留在本地）

## 快速开始

```bash
flutter pub get
flutter run -d macos      # 或 windows / linux / android / ios
```

## 文档

详细文档同时维护英文与中文两个版本。

| 主题 | English | 中文 |
| --- | --- | --- |
| 功能 | [Features](docs/en/features.md) | [功能说明](docs/zh/features.md) |
| 架构与数据 | [Architecture](docs/en/architecture.md) | [架构与数据](docs/zh/architecture.md) |
| 开发与测试 | [Development](docs/en/development.md) | [开发与测试](docs/zh/development.md) |

## 开源许可

本项目以 **GPL-3.0-or-later** 开源，完整条款见 [LICENSE](LICENSE)。

源码仓库：<https://github.com/whynbnb/mealtal>
