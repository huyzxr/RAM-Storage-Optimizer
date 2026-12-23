<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.6.3 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ 下载 v2.6.3 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.6.3/RAM_Storage_Optimizer_v2.6.3_huyzxr.zip)** ·
  **[📜 更新日志](CHANGELOG.md)**

</div>

---

## 简介

**RAM & Storage Optimizer v2.6.3** 是一款支持四语（**Tiếng Việt · English · 简体中文 · Русский**）的 **KernelSU / APatch / Magisk** 内核级优化模块，采用 **iOS 18 / 26 液态玻璃风格 WebUI（支持自动 / 浅色 / 深色模式）**，**100% 纯净专注 RAM（MGLRU、零卡顿 VM、CacheOomRanker、ZRAM、内存融合 UFS 写回/ZHP 实时监控）与存储（UFS 4.0 256KB 预读、F2FS GC/TRIM、安全清理）**。

- **纯净内存与存储优化**：绝不干预 CPU WALT、GPU KGSL、TCP 网络、界面动画缩放或 ART 应用编译，不增加发热与耗电。
- **Zero Daemon 零后台**：开机应用后立即退出，0 常驻进程。
- **0% 冲突黄金搭档**：可与 **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)** 完美共存。

---

## v2.6.3 更新亮点 — 更轻量的 WebUI 与独立生效的开关

- **开关只做一件事，并准确提示**：切换某项功能时只应用该功能。此前每次切换都会重新应用整个模式，并提示“已成功应用模式：balanced”。若系统未接受更改，WebUI 会明确提示。
- **更轻量的 WebUI**：状态读取约快 3 倍（`517 → 173 ms`，每次 `409 → 111` 个进程，骁龙 8s Gen 3 实测），每 10 秒自动刷新且滚动时暂停，移除滚动时需要重绘的模糊效果。
- **自动重试并显示错误**：SukiSU Nova 会静默丢弃页面刚打开时过早发送的命令；WebUI 现在约 1 秒后重发（此前需等待 5 秒）。
- **KernelSU / APatch**：检测到 `ksu.exec` 阻塞页面时自动改用 `ksu.spawn`*（仅经模拟测试，尚未在真机验证）*。

## v2.6.1 更新亮点 — Low-Churn：减少持续换页，内存加速不再适得其反

- **多任务（≥10 / 8 / <8 GB）**：`swappiness 90/105/115 → 70/85/100`，`max_cached 256/160 → 160/128`，ZRAM 不再持续压缩/解压，减少 CPU 开销（或有助于省电，尚未实测）。
- **游戏模式**：`swappiness 30 → 60`（≥10 GB）/ `50`，不再优先驱逐游戏贴图/资源缓存。
- **`dm-*` 预读 `256 → 128 KB`**（均衡与多任务），游戏模式保留 256 KB。
- **内存加速**：移除 `drop_caches=3`（清空页缓存导致应用重开变慢）与 `compact_memory=1`（引发卡顿），仅对 ZRAM 大页重压缩并 `zram compact`。
- **智能 Trim**：仅当 `/data` 剩余 < 10% 时执行 `pm trim-caches`，且只清理到 15% 剩余。

## v2.6.0 更新亮点 — 零卡顿应用启动、运存自动分级与实时 GitHub 作者卡片

- **消除应用冷启动卡顿 & 运存分级自适应（`6 / 8 / ≥10 GB`）**：
  - 全模式关闭主动内存整理（`compaction_proactiveness=0`），避免 `kcompactd` 抢锁引发的开启/切换掉帧。
  - 均衡模式精调为 **`swappiness=55` *(≥10G)* / `vfs_cache_pressure=50` / `dirty=15/3%`**，并将 `/data` `dm-*` 预读提升至 **`256 KB`**。
- **启用 `CacheOomRanker` & 现代后台上限**：
  - 放宽 `max_cached_processes` 至 **`128`** *(均衡)* / **`256`** *(多任务，≥10 GB 运存)*，开启 `use_oom_re_ranking=true` 显著提高热启动命中率。
- **WebUI 新增实时 GitHub 作者与源码卡片**：
  - 实时同步 `@huyzxr` GitHub 头像，内置作者主页、开源仓库与 Releases / MIT 许可证入口（四语完整支持）。

---

## 核心特性

- **Kernel 6.1 内存调优**：MGLRU (`0x0007`)、关闭 Swap VMA 预读、一键无重启内存整理与 ZRAM 重压缩、安全自定义 ZRAM（默认关闭保留原厂 ZHP）。
- **UFS 4.0 & F2FS 维护**：智能 `read_ahead_kb` (`256 / 128 KB`)、关闭 `iostats`、保留 WriteBooster、FSTRIM + 6 秒安全 F2FS GC、100% 安全缓存/崩溃日志与 `pm art cleanup` 残留清理。
- **实时温度监控与一键还原**：只读监测温控降频、可选解除 Phantom Procs 限制（适配 Termux/chroot）与原厂快照一键还原。

---

## 安装与校验

1. 下载 **[RAM_Storage_Optimizer_v2.6.3_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.6.3/RAM_Storage_Optimizer_v2.6.3_huyzxr.zip)**。
2. 在 **KernelSU / APatch / Magisk** 中刷入并重启。
3. 打开 **WebUI**（Magisk 可配合 **WebUI-X**）体验纯净 iOS 液态玻璃面板。

```text
SHA-256: 5184c6d632d8f075d8ed5615365340900d2f845e16146e76a31a8bc33302903d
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
