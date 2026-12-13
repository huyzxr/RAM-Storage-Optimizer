<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.3.2 iOS Liquid Glass Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=007aff&label=Release)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=34c759&label=Downloads)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![UI](https://img.shields.io/badge/WebUI-iOS%20Liquid%20Glass-5856d6?style=for-the-badge)](https://huyzxr.github.io/RAM-Storage-Optimizer/)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-af52de?style=for-the-badge&logo=linux&logoColor=white)](#key-features)
  [![License](https://img.shields.io/badge/License-MIT-636366?style=for-the-badge)](LICENSE)

  <br/>

  **[🇻🇳 Tiếng Việt](README.md)** · **🇺🇸 English** · **[🇨🇳 简体中文](README_ZH.md)** · **[🇷🇺 Русский](README_RU.md)**

  <br/>

  **[🌐 Landing Page & Interactive iOS WebUI Demo](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Download v2.3.2 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.3.2/RAM_Storage_Optimizer_v2.3.2_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Overview

**RAM & Storage Optimizer v2.3.2** is a 4-language (**VI · EN · 中文 · RU**) root module for **KernelSU / KernelSU Next / APatch / Magisk**, featuring an **iOS 18 / 26 Liquid Glass WebUI (Auto Light / Dark)** and precision Linux `GKI 6.1+` kernel tuning for **RAM (MGLRU, ZRAM, live UFS WB/ZHP monitor)**, **UFS 4.0 / F2FS**, **TCP (`fq_codel`)**, and **Thermal-Aware Gaming**.

- **Best-Only Defaults**: Only zero-tradeoff kernel optimizations are enabled out of the box — cool thermals and zero battery penalty.
- **Zero Daemon**: Applies parameters on boot and exits cleanly — **0 background processes**.
- **0% Conflict Companion**: Pairs seamlessly with **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)**.

---

## What's New in v2.3.2 — Live Extended RAM (UFS WB / ZHP) Monitor & Compatibility Guard

- **Live Extended RAM Telemetry on ZRAM Card**: Automatically detects `backing_dev`, `bd_stat`/`zram_wb/stat`, `ZHP`, and `zram_mcomp` to display live **`UFS WB`** (written MB or `OFF (In-RAM)`), **`ZHP`**, and **`App Comp`** chips plus Kernel Inspector details.
- **Extended RAM / Memory Fusion Guide & `lz4m` Recompression Priority**: Adds a 4-language in-UI compatibility callout (keep `Override Stock ZRAM = OFF` when system Extended RAM is ON; best 12 GB+ RAM guidance) and prioritizes lower-CPU `lz4m` over `zstd` when customizing ZRAM.
- **1-Tap Clear ART Compilation (`pm delete-dexopt + cleanup`)**: Reclaims gigabytes of user-app AOT `.odex`/`.art` storage safely in background with live progress, Stop button, and freed-space summary — **100% safe for app data**.

- **Adaptive Auto / Light / Dark Mode**: Automatically follows system appearance with an instant pill switcher in the floating glass navbar.
- **3 Apple-Widget Telemetry Rings**: Smooth circular gauges for **Physical RAM**, **Compressed ZRAM**, and **`/data` F2FS Storage** with color alerts under load.
- **Authentic iOS Craft**: Inset Grouped frosted glass lists, SF-Symbols-style squircle icons, spring-animated green iOS switches (`51×31px`), Segmented Controls, and Control Center 2×2 profile tiles.
- **Live Thermal & GPU Throttling Monitor**: Real-time Battery / CPU / Skin temperature and GPU/CPU X4 clock cap indicators.

---

## Key Features

- **Kernel 6.1 Memory**: MGLRU (`0x0007`) + `min_ttl_ms`, Swap VMA Readahead disabled, 1-tap zero-downtime RAM compact & ZRAM recompress, optional safe ZRAM customizer (`4–16 GB`, `lz4 / zstd / lzo-rle`).
- **UFS 4.0 & F2FS Maintenance**: Smart `read_ahead_kb` (`256 / 128 KB`), `iostats=0`, WriteBooster preserved, safe FSTRIM + 6s F2FS GC burst, and 100% safe cache/crash-log cleanup.
- **TCP Low-Bufferbloat & ART Compiler**: `tcp_slow_start_after_idle=0`, `tcp_fastopen=3`, `tcp_notsent_lowat`, `fq_codel`, plus background ARM64 ART compilation (`speed-profile` / `speed`) with live progress and Stop button.

---

## 4 Optimization Profiles

| Kernel Parameter | Balanced *(Default)* | Multitask Max | Gaming Steady FPS | Stock Defaults |
| :--- | :---: | :---: | :---: | :---: |
| **MGLRU (`lru_gen`)** | `0x0007 · 1000 ms` | `0x0007 · 1500 ms` | `0x0007 · 500 ms` | Factory Snapshot |
| **`vm.swappiness` / `vfs_cache`** | `80 / 80` | `130 / 65` | `40 / 100` | Factory Snapshot |
| **`min_free` / `wm_scale`** | `24 MB / 64` | `16 MB / 48` | `32 MB / 96` | Factory Snapshot |
| **UFS Scheduler / Read-Ahead** | `vkyber · 256 KB` | `vkyber · 128 KB` | `none · 128 KB` | Factory Snapshot |
| **CPU WALT / GPU KGSL Boost** | OFF *(Optional)* | OFF *(Optional)* | OFF *(Perf-per-Watt)* | Factory Snapshot |
| **TCP `slow_start` / `qdisc`** | `0 / fq_codel` | `0 / fq_codel` | `0 / fq_codel` | Factory Snapshot |
| **`max_cached_processes`** | `48` | `64` | `32` | Cleared |

---

## Installation & Checksum

1. Download **[RAM_Storage_Optimizer_v2.3.2_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.3.2/RAM_Storage_Optimizer_v2.3.2_huyzxr.zip)**.
2. Flash in **KernelSU / APatch / Magisk** and reboot.
3. Open **WebUI** (use **WebUI-X** on Magisk) to enjoy the iOS Liquid Glass interface and OTA `update.json` notifications.

```text
SHA-256: 3047ccf3869f25a6b77154a52e88251eae023f43c7fc5ee091aa8792e863100c
```

---

## Author & License

- Built by **[@huyzxr](https://github.com/huyzxr)** · Released under the **[MIT License](LICENSE)**.
