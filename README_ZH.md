<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.4.0 iOS Liquid Glass Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=007aff&label=版本)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=34c759&label=下载量)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![UI](https://img.shields.io/badge/WebUI-iOS%20Liquid%20Glass-5856d6?style=for-the-badge)](https://huyzxr.github.io/RAM-Storage-Optimizer/)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-af52de?style=for-the-badge&logo=linux&logoColor=white)](#核心特性)
  [![License](https://img.shields.io/badge/License-MIT-636366?style=for-the-badge)](LICENSE)

  <br/>

  **[🇻🇳 Tiếng Việt](README.md)** · **[🇺🇸 English](README_EN.md)** · **🇨🇳 简体中文** · **[🇷🇺 Русский](README_RU.md)**

  <br/>

  **[🌐 展示页面与 iOS WebUI 交互演示](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ 下载 v2.4.0 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.4.0/RAM_Storage_Optimizer_v2.4.0_huyzxr.zip)** ·
  **[📜 更新日志](CHANGELOG.md)**

</div>

---

## 简介

**RAM & Storage Optimizer v2.4.0** 是一款支持四语（**Tiếng Việt · English · 简体中文 · Русский**）的 **KernelSU / APatch / Magisk** 内核级优化模块，采用 **iOS 18 / 26 液态玻璃风格 WebUI（支持自动 / 浅色 / 深色模式）**，专注 **RAM (MGLRU、ZRAM、内存融合 UFS 写回/ZHP 实时监控)**、**分应用 ART 编译管理与清除**、**UFS 4.0 / F2FS**、**TCP (`fq_codel`)** 与 **温控稳帧游戏模式**。

- **零副作用精简默认**：仅默认开启真正有效的内核优化项，不增加发热或耗电。
- **Zero Daemon 零后台**：开机应用后立即退出，0 常驻进程。
- **0% 冲突黄金搭档**：可与 **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)** 完美共存。

---

## v2.4.0 更新亮点 — 已编译 ART 应用列表与单个应用一键清除

- **WebUI 新增「已编译的 ART 应用」管理面板**：自动扫描已进行 AOT 编译（`speed` / `speed-profile`）的用户应用，按 `oat/` 体积从大到小排列，支持**包名搜索与按模式筛选**。
- **支持单个应用清除 + 保留一键清除全部**：可精准清除单个高占用应用的 ART 编译文件并显示释放空间，同时保留上方「清除全部 ART 编译」按钮。
- **内置 `speed-profile` 与 `speed` 对比说明（4 语言）**：直观展示原理、耗时与空间占用（`~0.3–1 GB` vs `10–20 GB`）。
- **ZRAM 卡片新增内存融合实时状态**：自动读取 `backing_dev`、`zram_wb/stat`、`ZHP` 与 `zram_mcomp`，同屏显示 **`UFS 写回`**（已写容量或`关（纯内存）`）、**`ZHP`** 与 **`后台压缩`** 状态。
- **4 语言内存融合兼容建议 & `lz4m` 优先重压缩**：WebUI 内置 12 GB+ 运存最佳设置建议（开启系统内存融合时建议保持「覆盖默认 ZRAM = 关闭」），并在自定义 ZRAM 时优先采用更低 CPU 负载的 `lz4m` 重压缩。
- **一键清除 ART 编译（释放存储空间）**：调用系统原生 `pm delete-dexopt`（旧系统自动回退 `--reset`）+ `pm art cleanup`，后台安全清除用户应用 AOT 编译文件并实时显示进度与释放容量，**100% 不丢失应用数据**。

- **自动 / 浅色 / 深色三态主题**：跟随系统自动切换，亦可在悬浮毛玻璃顶栏一键切换。
- **Apple 小组件风格三环监控**：直观显示 **物理内存 RAM**、**ZRAM 交换** 与 **`/data` F2FS 存储** 的实时占用。
- **原汁原味 iOS 设计语言**：Inset Grouped 分组玻璃卡片、SF 风格圆角矩形图标、绿色弹簧开关 (`51×31px`)、分段控制器与控制中心 2×2 模式卡片。
- **实时温度与 GPU 降频监控**：同屏监测电池/CPU/机身温度及 GPU/CPU X4 上限频率。

---

## 核心特性

- **Kernel 6.1 内存调优**：MGLRU (`0x0007`)、关闭 Swap VMA 预读、一键无重启内存整理与 ZRAM 重压缩、安全自定义 ZRAM（默认关闭保留原厂 ZHP）。
- **UFS 4.0 & F2FS 维护**：智能 `read_ahead_kb` (`256 / 128 KB`)、关闭 `iostats`、保留 WriteBooster、FSTRIM + 6 秒安全 F2FS GC、100% 安全缓存与崩溃日志清理。
- **TCP 低缓冲膨胀与 ART 编译**：`tcp_slow_start_after_idle=0`、`TFO=3`、`fq_codel`，支持后台 ARM64 ART 编译：
  - **`speed-profile`（推荐）**：Google AOSP 官方标准（约 1–3 分钟、占 ~0.3–1 GB），仅编译常用代码路径，兼顾流畅与省空间。
  - **`speed`（全量 / 占空间大）**：100% 全量编译用户应用（约 5–15 分钟、**占 10–20 GB**），仅建议剩余空间 **> 40 GB** 时使用，随时可点**清除 ART 编译**一键恢复。

---

## 安装与校验

1. 下载 **[RAM_Storage_Optimizer_v2.4.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.4.0/RAM_Storage_Optimizer_v2.4.0_huyzxr.zip)**。
2. 在 **KernelSU / APatch / Magisk** 中刷入并重启。
3. 打开 **WebUI**（Magisk 可配合 **WebUI-X**）体验全新 iOS 液态玻璃面板。

```text
SHA-256: 079cfc3842860566dcac6d5cdae89e45af77409eb3b13b933534c954a4fb546f
```

---

## 作者与许可

- 由 **[@huyzxr](https://github.com/huyzxr)** 开发 · 基于 **[MIT License](LICENSE)** 开源。
