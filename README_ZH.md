<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.5.0 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ 下载 v2.5.0 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.5.0/RAM_Storage_Optimizer_v2.5.0_huyzxr.zip)** ·
  **[📜 更新日志](CHANGELOG.md)**

</div>

---

## 简介

**RAM & Storage Optimizer v2.5.0** 是一款支持四语（**Tiếng Việt · English · 简体中文 · Русский**）的 **KernelSU / APatch / Magisk** 内核级优化模块，采用 **iOS 18 / 26 液态玻璃风格 WebUI（支持自动 / 浅色 / 深色模式）**，**100% 纯净专注 RAM（MGLRU、ZRAM、内存融合 UFS 写回/ZHP 实时监控）与存储（UFS 4.0、F2FS GC/TRIM、安全清理）**。

- **纯净内存与存储优化**：绝不干预 CPU WALT、GPU KGSL、TCP 网络、界面动画缩放或 ART 应用编译，不增加发热与耗电。
- **Zero Daemon 零后台**：开机应用后立即退出，0 常驻进程。
- **0% 冲突黄金搭档**：可与 **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)** 完美共存。

---

## v2.5.0 更新亮点 — 纯净 RAM 与存储精简版

- **彻底移除「系统流畅度增强」模块**：从核心脚本与 WebUI 中完整移除 CPU WALT 触控加速与 uclamp、`sched_schedstats`、Adreno GPU KGSL、TCP `fq_codel`、动画缩放与 ART 编译/管理面板，安装包体积由 ~67 KB 精简至 **47 KB**。
- **平滑无感升级迁移**：从 `< 2.5.0` 升级时自动清理旧配置键（`CPU_OPT`、`GPU_OPT`、`NET_OPT`、`ANIM_SCALE`）并还原被修改过的动画缩放，完整保留你的模式、ZRAM 与语言设置。
- **完整保留所有核心能力与监控**：
  - **自动 / 浅色 / 深色 iOS 液态玻璃界面** 与 **Apple 小组件风格三环监控**（RAM / ZRAM / `/data` F2FS）。
  - **ZRAM 卡片内存融合实时监控**：显示 **`UFS 写回`**、**`ZHP`** 与 **`后台压缩`** 状态，自定义 ZRAM 优先 `lz4m` 重压缩。
  - **只读实时温度与频率监控**：保留电池 / CPU / 机身温度以及 GPU Max / CPU X4 频率监控，只读不干预。

---

## 核心特性

- **Kernel 6.1 内存调优**：MGLRU (`0x0007`)、关闭 Swap VMA 预读、一键无重启内存整理与 ZRAM 重压缩、安全自定义 ZRAM（默认关闭保留原厂 ZHP）。
- **UFS 4.0 & F2FS 维护**：智能 `read_ahead_kb` (`256 / 128 KB`)、关闭 `iostats`、保留 WriteBooster、FSTRIM + 6 秒安全 F2FS GC、100% 安全缓存/崩溃日志与 `pm art cleanup` 残留清理。
- **实时温度监控与一键还原**：只读监测温控降频、可选解除 Phantom Procs 限制（适配 Termux/chroot）与原厂快照一键还原。

---

## 安装与校验

1. 下载 **[RAM_Storage_Optimizer_v2.5.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.5.0/RAM_Storage_Optimizer_v2.5.0_huyzxr.zip)**。
2. 在 **KernelSU / APatch / Magisk** 中刷入并重启。
3. 打开 **WebUI**（Magisk 可配合 **WebUI-X**）体验纯净 iOS 液态玻璃面板。

```text
SHA-256: 0ab09818902930931b64de43132ad0fa943d78406622b9efd15d789e8c6833af
```

---

## 作者与许可

- 由 **[@huyzxr](https://github.com/huyzxr)** 开发 · 基于 **[MIT License](LICENSE)** 开源。
