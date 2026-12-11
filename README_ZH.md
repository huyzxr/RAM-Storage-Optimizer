<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.3.1 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ 下载 v2.3.1 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.3.1/RAM_Storage_Optimizer_v2.3.1_huyzxr.zip)** ·
  **[📜 更新日志](CHANGELOG.md)**

</div>

---

## 简介

**RAM & Storage Optimizer v2.3.1** 是一款支持四语（**Tiếng Việt · English · 简体中文 · Русский**）的 **KernelSU / APatch / Magisk** 内核级优化模块，全新采用 **iOS 18 / 26 液态玻璃风格 WebUI（支持自动 / 浅色 / 深色模式）**，专注 **RAM (MGLRU、ZRAM)**、**UFS 4.0 / F2FS**、**TCP (`fq_codel`)** 与 **温控稳帧游戏模式**。

- **零副作用精简默认**：仅默认开启真正有效的内核优化项，不增加发热或耗电。
- **Zero Daemon 零后台**：开机应用后立即退出，0 常驻进程。
- **0% 冲突黄金搭档**：可与 **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)** 完美共存。

---

## v2.3.1 更新亮点 — iOS 18/26 液态玻璃 UI 与一键清除 ART 编译

- **一键清除 ART 编译（释放存储空间）**：调用系统原生 `pm delete-dexopt`（旧系统自动回退 `--reset`）+ `pm art cleanup`，后台安全清除用户应用 AOT 编译文件并实时显示进度与释放容量，**100% 不丢失应用数据**。

- **自动 / 浅色 / 深色三态主题**：跟随系统自动切换，亦可在悬浮毛玻璃顶栏一键切换。
- **Apple 小组件风格三环监控**：直观显示 **物理内存 RAM**、**ZRAM 交换** 与 **`/data` F2FS 存储** 的实时占用。
- **原汁原味 iOS 设计语言**：Inset Grouped 分组玻璃卡片、SF 风格圆角矩形图标、绿色弹簧开关 (`51×31px`)、分段控制器与控制中心 2×2 模式卡片。
- **实时温度与 GPU 降频监控**：同屏监测电池/CPU/机身温度及 GPU/CPU X4 上限频率。

---

## 核心特性

- **Kernel 6.1 内存调优**：MGLRU (`0x0007`)、关闭 Swap VMA 预读、一键无重启内存整理与 ZRAM 重压缩、安全自定义 ZRAM（默认关闭保留原厂 ZHP）。
- **UFS 4.0 & F2FS 维护**：智能 `read_ahead_kb` (`256 / 128 KB`)、关闭 `iostats`、保留 WriteBooster、FSTRIM + 6 秒安全 F2FS GC、100% 安全缓存与崩溃日志清理。
- **TCP 低缓冲膨胀与 ART 编译**：`tcp_slow_start_after_idle=0`、`TFO=3`、`fq_codel`，支持后台 ARM64 ART 编译（`speed-profile` / `speed`）与实时进度控制。

---

## 安装与校验

1. 下载 **[RAM_Storage_Optimizer_v2.3.1_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.3.1/RAM_Storage_Optimizer_v2.3.1_huyzxr.zip)**。
2. 在 **KernelSU / APatch / Magisk** 中刷入并重启。
3. 打开 **WebUI**（Magisk 可配合 **WebUI-X**）体验全新 iOS 液态玻璃面板。

```text
SHA-256: 012e3791e5059e4c09595dac4c75092bdcd11ef35a3bcb8e450891c62f9da8af
```

---

## 作者与许可

- 由 **[@huyzxr](https://github.com/huyzxr)** 开发 · 基于 **[MIT License](LICENSE)** 开源。
