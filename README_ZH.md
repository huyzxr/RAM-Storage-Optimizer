<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.7.0 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ 下载 v2.7.0 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.7.0/RAM_Storage_Optimizer_v2.7.0_huyzxr.zip)** ·
  **[📜 更新日志](CHANGELOG.md)**

</div>

---

## 简介

**RAM & Storage Optimizer v2.7.0** 是一款支持四语（**Tiếng Việt · English · 简体中文 · Русский**）的 **KernelSU / APatch / Magisk** 内核级优化模块，采用 **iOS 18 / 26 液态玻璃风格 WebUI（支持自动 / 浅色 / 深色模式）**。模块只专注于 **RAM（为界面预留空闲内存、把 swappiness 设到应用真正所在的分组、ZRAM、内存融合 UFS 写回/ZHP 实时监控）** 与 **存储（F2FS 整理、TRIM、安全清理）**，适用于 Linux `GKI 6.1+`。

- **只改有理由的参数**：MGLRU、THP、I/O 调度器与预读保持系统默认；每个值写入后都会回读，确认系统已接受。
- **纯净内存与存储优化**：不干预 CPU WALT、GPU KGSL、TCP 网络、界面动画缩放或 ART 应用编译。
- **Zero Daemon 零后台**：开机应用后立即退出，0 常驻进程。
- **0% 冲突黄金搭档**：可与 **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)** 完美共存。

---

## v2.7.0 更新亮点 — 修复核心问题，只改有理由的参数

- **swappiness 现在真正作用于应用**：旧版写入 `vm.swappiness`，但 Android 把应用放在有独立数值的 `/dev/memcg/apps/*` 分组中。现在多任务模式直接设置应用分组。
- **预留更多空闲内存**：`watermark_scale_factor` 为 `150 / 120 / 200`（均衡 / 多任务 / 游戏），目的是减少界面等待内存回收。因此 12 GB 机型的“可用内存”会显示低约 0.3–0.4 GB，这部分是预留，并未丢失。
- **恢复厂商设置**：MGLRU、THP、预读与 I/O 队列。如需 MGLRU，可在 WebUI 中开启。
- **不再误报“OK”**：WebUI 会列出系统未接受的每一项。
- **还原更准确**：每次内核启动都会重新保存默认值，卸载时只恢复模块改动过的内容。
- **自定义 ZRAM、F2FS 整理与缓存清理更安全**：新 ZRAM 创建失败时恢复原配置；F2FS 整理最长 45 秒，完成后提前停止；只删除超过 1 天的缓存文件。
- **统计界面等待内存的次数**（≥16 ms、≥33 ms），显示在模式选择下方，便于自行比较各模式*（需要内核提供该计数器，例如 vivo / iQOO）*。
- 移除两个无效开关：`CacheOomRanker` 与 Swap VMA 预读。

> 已针对 6–24 GB 内存的机型进行模拟测试，并在 V2352A 上做过演练（只输出，不写入）。与 v2.6.3 相比卡顿减少多少，尚未实测。

## v2.6.3 更新亮点 — 更轻量的 WebUI 与独立生效的开关

- **开关只做一件事，并准确提示**：切换某项功能时只应用该功能，不再重新应用整个模式。
- **更轻量的 WebUI**：状态读取约快 3 倍（`517 → 173 ms`，每次 `409 → 111` 个进程，骁龙 8s Gen 3 实测），每 10 秒自动刷新且滚动时暂停，移除滚动时需要重绘的模糊效果。
- **自动重试并显示错误**：SukiSU Nova 会静默丢弃页面刚打开时过早发送的命令；WebUI 约 1 秒后重发。
- **KernelSU / APatch**：检测到 `ksu.exec` 阻塞页面时自动改用 `ksu.spawn`*（仅经模拟测试，尚未在真机验证）*。

更早的版本请见[更新日志](CHANGELOG.md)。

---

## 核心特性

- **内核内存调优**：空闲内存水位不低于系统默认；swappiness 作用于应用分组（桌面、SystemUI、`system_server` 与相机保持默认）；MGLRU 可选；一键 ZRAM 重压缩与整理；安全自定义 ZRAM（默认关闭，保留原厂 ZHP）。
- **UFS & F2FS 维护**：F2FS 整理最长 45 秒并可提前停止、TRIM、可选 I/O 调度器、WriteBooster 与预读保持默认、清理超过 1 天的应用缓存与崩溃日志、`pm art cleanup` 清除残留 ODEX。
- **实时监控与一键还原**：只读监测温度与降频、统计界面等待内存的次数*（vivo / iQOO 内核）*、可选解除 Phantom Procs 限制（适配 Termux/chroot），每次内核启动保存默认值并可一键还原。

---

## 4 种模式对比

| 内核 / 系统参数 | 均衡 *(默认)* | 极限多任务 | 游戏 | 系统默认 |
| :--- | :---: | :---: | :---: | :---: |
| **`watermark_scale_factor`** ¹ | `150` | `120` | `200` | 默认 |
| **`min_free_kbytes`** ¹ | `24 MB` | 默认 | `32 MB` | 默认 |
| **应用分组 swappiness** | 默认 | `130` | 默认 | 默认 |
| **`max_cached_processes` *(≥10G / 8G / <8G)*** ¹ | `128 / 96 / 64` | `160 / 128 / 96` | 默认 | 默认 |
| **`vfs_cache_pressure`** | `50` | `50` | `50` | 默认 |
| **`dirty_ratio` / `dirty_bg`** | `15% / 3%` | `15% / 3%` | `20% / 5%` | 默认 |
| **`dirty_expire` / `writeback`** | `3 s / 5 s` | `3 s / 5 s` | `5 s / 10 s` | 默认 |
| **MGLRU、I/O 调度器** | 默认 *(可选)* | 默认 *(可选)* | 默认 *(可选)* | 默认 |
| **THP、预读、I/O 队列** | 不改动 | 不改动 | 不改动 | 不改动 |

¹ *只会调高，绝不低于系统默认值。大内存机型会自动降低 `watermark_scale_factor`，使预留量不超过约 560 MB。*

---

## 安装与校验

1. 下载 **[RAM_Storage_Optimizer_v2.7.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.7.0/RAM_Storage_Optimizer_v2.7.0_huyzxr.zip)**。
2. 在 **KernelSU / APatch / Magisk** 中刷入并重启。
3. 打开 **WebUI**（Magisk 可配合 **WebUI-X**）体验纯净 iOS 液态玻璃面板。

```text
SHA-256: 5964c3e3034050a1b4ccf82ee358e816996a0891d28be6cd747a7680472c5975
```

---

## 作者与源码

<table>
  <tr>
    <td align="center" width="110">
      <a href="https://github.com/huyzxr">
        <img src="https://github.com/huyzxr.png?size=160" width="84" height="84" alt="Avatar @huyzxr" />
      </a>
    </td>
    <td>
      <strong>作者：</strong><a href="https://github.com/huyzxr"><strong>@huyzxr</strong></a> <em>（实时同步 GitHub 头像）</em><br/>
      <strong>开源仓库：</strong><a href="https://github.com/huyzxr/RAM-Storage-Optimizer">github.com/huyzxr/RAM-Storage-Optimizer</a><br/>
      <strong>许可证：</strong><a href="LICENSE">MIT License</a> · <strong>OTA：</strong><a href="update.json"><code>update.json</code></a>
    </td>
  </tr>
</table>
