<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.5.0 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ Download v2.5.0 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.5.0/RAM_Storage_Optimizer_v2.5.0_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Overview

**RAM & Storage Optimizer v2.5.0** is a 4-language (**VI · EN · 中文 · RU**) root module for **KernelSU / KernelSU Next / APatch / Magisk**, featuring an **iOS 18 / 26 Liquid Glass WebUI (Auto Light / Dark)** and **100% pure Linux `GKI 6.1+` kernel tuning for RAM (MGLRU, ZRAM, live UFS WB/ZHP monitor) and Storage (UFS 4.0, F2FS GC/TRIM, safe cache cleanup)**.

- **Pure RAM & Storage — Zero Out-of-Scope Tweaks**: Never touches CPU WALT, GPU KGSL, TCP network, Animation Scale, or ART app compilation — zero extra heat, zero battery penalty, zero ROM conflicts.
- **Zero Daemon**: Applies parameters on boot and exits cleanly — **0 background processes**.
- **0% Conflict Companion**: Pairs seamlessly with **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)**.

---

## What's New in v2.5.0 — Pure RAM & Storage Edition

- **Completely Removed System Smoothness Suite**: Removed CPU WALT Touch Boost & uclamp, `sched_schedstats`, Adreno GPU KGSL tweaks, TCP `fq_codel`, Animation Scale, and the ART Compiler/Apps Manager from both the engine and WebUI — cutting module ZIP size from ~67 KB down to **47 KB**.
- **Clean Automatic Upgrade Migration**: Upgrading from `< 2.5.0` strips obsolete config keys (`CPU_OPT`, `GPU_OPT`, `NET_OPT`, `ANIM_SCALE`), restores stock animation scales if previously modified, and preserves your Profile, ZRAM, and Language settings.
- **All Core RAM, Storage & Monitoring Features Retained**:
  - **Adaptive Auto / Light / Dark iOS Liquid Glass UI** with **3 Apple-Widget Telemetry Rings** (RAM, ZRAM, `/data` F2FS).
  - **Live Extended RAM Telemetry on ZRAM Card**: Displays live **`UFS WB`** (`backing_dev` written MB or `OFF (In-RAM)`), **`ZHP`**, and **`App Comp`** (`zram_mcomp`) chips plus `lz4m` priority when overriding ZRAM.
  - **Read-Only Live Thermal & Clock Throttling Monitor**: Displays Battery / CPU / Skin temperatures and GPU Max / CPU X4 caps without modifying clocks.

---

## Key Features

- **Kernel 6.1 Memory**: MGLRU (`0x0007`) + `min_ttl_ms`, Swap VMA Readahead disabled, 1-tap zero-downtime RAM compact & ZRAM recompress, optional safe ZRAM customizer (`4–16 GB`, `lz4 / zstd / lzo-rle` with `lz4m` priority).
- **UFS 4.0 & F2FS Maintenance**: Smart `read_ahead_kb` (`256 / 128 KB`), `iostats=0`, WriteBooster preserved, safe FSTRIM + 6s F2FS GC burst, and 100% safe cache/crash-log + `pm art cleanup` orphaned ODEX cleaner.
- **Live Thermal Monitor & Instant Rollback**: Read-only temperature & clock cap indicator, optional Phantom Process Killer fix for Termux/chroot, and automatic factory snapshot rollback.

---

## 4 Optimization Profiles

| Kernel Parameter | Balanced *(Default)* | Multitask Max | Gaming Steady FPS | Stock Defaults |
| :--- | :---: | :---: | :---: | :---: |
| **MGLRU (`lru_gen`)** | `0x0007 · 1000 ms` | `0x0007 · 1500 ms` | `0x0007 · 500 ms` | Factory Snapshot |
| **`vm.swappiness` / `vfs_cache`** | `80 / 80` | `130 / 65` | `40 / 100` | Factory Snapshot |
| **`min_free` / `wm_scale`** | `24 MB / 64` | `16 MB / 48` | `32 MB / 96` | Factory Snapshot |
| **`compaction_proactiveness`** | `10` | `15` | `0` | Factory Snapshot |
| **Swap VMA Readahead** | `false` *(OFF)* | `false` *(OFF)* | `false` *(OFF)* | Factory Snapshot |
| **UFS Scheduler / Read-Ahead** | `vkyber · 256 KB` | `vkyber · 128 KB` | `none · 128 KB` | Factory Snapshot |
| **F2FS `ram_thresh` / `iostats`** | `1 / 0` | `2 / 0` | `1 / 0` | Factory Snapshot |
| **`max_cached_processes`** | `48` | `64` | `32` | Cleared |

---

## Installation & Checksum

1. Download **[RAM_Storage_Optimizer_v2.5.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.5.0/RAM_Storage_Optimizer_v2.5.0_huyzxr.zip)**.
2. Flash in **KernelSU / APatch / Magisk** and reboot.
3. Open **WebUI** (use **WebUI-X** on Magisk) to enjoy the iOS Liquid Glass interface and OTA `update.json` notifications.

```text
SHA-256: 0ab09818902930931b64de43132ad0fa943d78406622b9efd15d789e8c6833af
```

---

## Author & License

- Built by **[@huyzxr](https://github.com/huyzxr)** · Released under the **[MIT License](LICENSE)**.
