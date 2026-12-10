<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=2563eb&label=Release)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=10b981&label=Downloads)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![Android](https://img.shields.io/badge/Android-14%20%E2%80%93%2016-3ddc84?style=for-the-badge&logo=android&logoColor=white)](#compatibility)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-7c3aed?style=for-the-badge&logo=linux&logoColor=white)](#highlights)
  [![License](https://img.shields.io/badge/License-MIT-475569?style=for-the-badge)](LICENSE)

  <br/>

  **[🇻🇳 Tiếng Việt](README.md)** · **🇺🇸 English** · **[🇨🇳 简体中文](README_ZH.md)** · **[🇷🇺 Русский](README_RU.md)**

  <br/>

  **[🌐 Landing Page & Interactive WebUI Demo](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Download v2.1.1 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.1.1/RAM_Storage_Optimizer_v2.1.1_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Overview

**RAM & Storage Optimizer v2.1.1** is a multi-language (**Vietnamese · English · Simplified Chinese · Russian**) root module for **KernelSU / KernelSU Next / APatch / Magisk** delivering real, measurable Linux kernel (`GKI 6.1+`) optimizations across **RAM**, **ZRAM**, **UFS 4.0 / F2FS**, and **System Smoothness** (**CPU WALT Touch Boost, uclamp, Adreno GPU, ART App Compiler, UI Animation Scale & TCP Low-Latency**) — **zero placebo, zero unsafe frequency locks, zero permanent background daemon**.

Engineered and verified on **Snapdragon 8s Gen 3 (SM8635 / PD2352)** with dynamic sysfs/frequency auto-detection so it works safely on **OriginOS 5 (Android 15)**, **OriginOS 6 (Android 16)**, and other Android 14–16 devices.

---

## Highlights

### 1. Kernel-Level RAM & ZRAM Optimization
- **MGLRU (Multi-Gen LRU)**: Unlocks `/sys/kernel/mm/lru_gen/enabled` (`0x0007`) + profile-tuned `min_ttl_ms` to protect hot working sets, slash direct reclaim stalls, and improve `kswapd` efficiency.
- **Swap VMA Readahead OFF (`vma_ra_enabled=false`)**: Eliminates unnecessary decompression of adjacent ZRAM pages.
- **Zero-Downtime Live RAM Boost**: Runs `sync` → `drop_caches=3` → `compact_memory=1` → `zram0/recompress` (`lz4m`/`zstd`) → `zram0/compact=1` without `swapoff`.
- **Safe Optional ZRAM Customizer**: Keeps stock ZRAM & OriginOS ZHP/Memory Fusion untouched by default. When custom ZRAM (`4–16 GB`, `lz4` / `zstd` / `lzo-rle`) is enabled, enforces a `MemAvailable > SwapUsed + 1 GB` safety guard and cleanly pauses/resumes `zhpd`.

### 2. Full System Smoothness Suite
- **CPU WALT Touch Boost & uclamp**: Auto-detects SoC CPU policies & frequency tables, extends touch boost to big clusters (`Cortex-A720`), sets `down_rate_limit_us` (`15–25 ms`) to prevent 120Hz frame-to-frame drops, tunes `upmigrate / downmigrate`, disables `sched_schedstats=0`, and enables `top-app` `uclamp` latency priority.
- **Adreno GPU (KGSL) Tuning**: Raises `idle_timer` (`100–200 ms`) so GPU stays warm across scrolls/frames and sets `bus_split=0` in Gaming.
- **Background ART App Compiler**: Pre-compiles installed user apps (`speed-profile` or `speed`) to native ARM64 code with a live progress bar and Stop button right in WebUI — 20–40% faster app launch & smoother scrolling.
- **UI Animation Scale**: 1-tap switcher (`Stock / 0.5x / 0.75x / 0.85x / 1.0x`).
- **TCP Low-Latency**: Disables `tcp_slow_start_after_idle=0`, enables Fast Open (`3`), tunes `tcp_low_latency` & `tcp_notsent_lowat`, and prefers `fq_codel` when supported.

### 3. UFS 4.0 & F2FS Storage + 100% Safe Maintenance
- Reduces `read_ahead_kb` (`256 / 128 KB`) to prevent random read amplification, disables `iostats` overhead, keeps **UFS WriteBooster** enabled.
- **FSTRIM + Bounded 6s F2FS GC Burst** (with `trap` guarantee restoring `gc_urgent=0`).
- **100% Safe Cache & Crash Log Cleanup**: Only calls `pm trim-caches`, cleans `Android/data/*/cache/*`, removes `tombstones`/`anr`/`dropbox` crash logs, and supports `pm art cleanup`. Never touches user media, logins, `code_cache`, or `Android/obb`.

### 4. Multi-Language WebUI (VI / EN / 中文 / RU) & Zero Daemon
- Instant language switcher (`VI | EN | 中文 | RU`) with automatic system locale detection across WebUI, installer, and Action button.
- Automatic `stock_snapshot.conf` backup on first boot — switching to **Stock** or uninstalling restores exact factory parameters.
- **0 KB background daemon**: `service.sh` applies tweaks after boot settles and exits completely.

---

## Profile Comparison

| Kernel / System Parameter | ⚖️ Balanced *(Default)* | 🧩 Multitask Max | 🎮 Gaming & Fast | ↩️ Stock |
| :--- | :---: | :---: | :---: | :---: |
| **MGLRU (`lru_gen`)** | `0x0007 · 1000 ms` | `0x0007 · 1500 ms` | `0x0007 · 500 ms` | Factory snapshot |
| **`vm.swappiness` / `vfs_cache`** | `80 / 80` | `130 / 65` | `40 / 100` | Factory snapshot |
| **`min_free` / `wm_scale`** | `24 MB / 64` | `16 MB / 48` | `32 MB / 96` | Factory snapshot |
| **UFS Scheduler / Read-Ahead** | `vkyber · 256 KB` | `vkyber · 128 KB` | `none · 128 KB` | Factory snapshot |
| **WALT `down_rate_limit`** | `15 / 15 / 12 ms` | `15 / 15 / 12 ms` | `25 / 25 / 20 ms` | Factory snapshot |
| **WALT Touch Boost** | `2 clusters (100 ms)` | `2 clusters (110 ms)` | `3 clusters (120 ms)` | Factory snapshot |
| **`schedstats` / `top-app uclamp`** | `0 / min 5%` | `0 / min 5%` | `0 / min 15%` | Factory snapshot |
| **Adreno `idle` / `bus_split`** | `120 ms / 1` | `100 ms / 1` | `200 ms / 0` | Factory snapshot |
| **`max_cached_processes`** | `48` | `64` | `32` | Override removed |

---

## Compatibility & Installation

| Environment | Status | Notes |
| :--- | :---: | :--- |
| **OriginOS 6 (Android 16)** | ✅ Verified | Tested directly on PD2352 (Snapdragon 8s Gen 3) |
| **OriginOS 5 (Android 15)** | ✅ Stable | Keep *Override Stock ZRAM* OFF if Memory Fusion is enabled |
| **Android 14 – 16 (GKI 6.1+)** | ✅ Supported | Auto-detects `f2fs`, `sd*`, `ufshc`, `policy*`, `walt`, `kgsl`, `lru_gen` |
| **KernelSU / KSU Next / APatch** | ✅ Full | Native WebUI + Action + `updateJson` auto-updates |
| **Magisk 27+** | ✅ Full | Action + `updateJson` (use **WebUI-X** for WebUI) |

1. Download `RAM_Storage_Optimizer_v2.1.1_huyzxr.zip` from **[Releases](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)**.
2. Flash in **KernelSU / APatch / Magisk Manager** and **reboot**.
3. Open the module **WebUI** to monitor live telemetry, switch profiles, or run 1-tap optimization.

---

## Author & License

- Created by **[@huyzxr](https://github.com/huyzxr)** · Licensed under **[MIT](LICENSE)**
