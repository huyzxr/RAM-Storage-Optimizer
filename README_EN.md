<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.6.3 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ Download v2.6.3 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.6.3/RAM_Storage_Optimizer_v2.6.3_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Overview

**RAM & Storage Optimizer v2.6.3** is a 4-language (**VI · EN · 中文 · RU**) root module for **KernelSU / KernelSU Next / APatch / Magisk**, featuring an **iOS 18 / 26 Liquid Glass WebUI (Auto Light / Dark)** and **100% pure Linux `GKI 6.1+` kernel tuning for RAM (MGLRU, Zero-Stall VM, CacheOomRanker, ZRAM, live UFS WB/ZHP monitor) and Storage (UFS 4.0, F2FS GC/TRIM, safe cache cleanup)**.

- **Pure RAM & Storage — Zero Out-of-Scope Tweaks**: Never touches CPU WALT, GPU KGSL, TCP network, Animation Scale, or ART app compilation — zero extra heat, zero battery penalty, zero ROM conflicts.
- **Zero Daemon**: Applies parameters on boot and exits cleanly — **0 background processes**.
- **0% Conflict Companion**: Pairs seamlessly with **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)**.

---

## What's New in v2.6.3 — Lighter WebUI & Per-Feature Switches

- **Switches do one thing and say so**: toggling a feature applies only that feature. Previously every toggle re-applied the whole profile and reported "Applied profile 'balanced'". The WebUI now tells you when the system rejects a change.
- **Lighter WebUI**: status reads are about 3x faster (`517 → 173 ms`, `409 → 111` processes per read, measured on Snapdragon 8s Gen 3), auto-refresh runs every 10 s and waits while you scroll, and the blur effects that had to be redrawn on scroll are gone.
- **Automatic retry & visible errors**: SukiSU Nova silently drops commands sent too early while the page opens; the WebUI now resends after about 1 s (it used to take 5 s).
- **KernelSU / APatch**: switches to `ksu.spawn` when `ksu.exec` is found to block the page *(tested in simulation only, not on a real device)*.

## What's New in v2.6.1 — Low-Churn: Less Constant Swapping, Non-Destructive RAM Boost

- **Multitask (≥10 / 8 / <8 GB)**: `swappiness 90/105/115 → 70/85/100`, `max_cached 256/160 → 160/128` — stops constant ZRAM compress/decompress churn (measured ~2.5 MB/s non-stop swap-out on v2.6.0), less CPU work (may also save battery; not measured).
- **Gaming**: `swappiness 30 → 60` *(≥10 GB)* / `50` — no longer evicts game texture/asset file cache first.
- **`dm-*` read-ahead `256 → 128 KB`** for Balanced & Multitask (app launches are mostly random reads). Gaming keeps 256 KB.
- **Boost RAM**: removed `drop_caches=3` (wipes page cache already counted in MemAvailable → slower relaunches) and `compact_memory=1` (causes stalls). Now only ZRAM huge-page recompress + `zram compact`.
- **Smart Trim**: `pm trim-caches` runs only when `/data` has < 10% free and trims just enough to reach 15%, instead of wiping every app's internal cache.

## What's New in v2.6.0 — Zero-Stall App Launch, RAM-Tier Scaling & Live GitHub Author Card

- **Zero-Stall App Launch & RAM-Tier Adaptive VM (`6 / 8 / 10+ GB`)**:
  - Sets **`vm.compaction_proactiveness=0`** across all profiles to eliminate background `kcompactd` memory-lock stalls during app opens and switches.
  - Tunes Balanced to **`swappiness=55` *(≥10 GB)*, `vfs_cache_pressure=50`, `dirty=15/3%`** to keep hot apps uncompressed in physical RAM and preserve APK/DEX caches.
  - Raises **`dm-* read_ahead_kb=256 KB`** + `add_random=0` to accelerate Cold Start sequential reads on encrypted `/data`.
- **Android `CacheOomRanker` (`use_oom_re_ranking=true`) & Modern `max_cached_processes`**:
  - Expands cached process headroom to **`128`** *(Balanced)* / **`256`** *(Multitask)* on 10 GB+ RAM devices and enables `CacheOomRanker` to boost instant **Hot Starts**.
- **Real-Time GitHub Author & Open Source Card in WebUI**:
  - Adds a dedicated **Author & Source** card inside the iOS Liquid Glass WebUI & GitHub Pages with a **live-synced `@huyzxr` GitHub avatar**, profile link, source repository link, and Releases/MIT License entry across all 4 languages.

---

## Key Features

- **Kernel 6.1 Memory**: MGLRU (`0x0007`) + `min_ttl_ms`, Swap VMA Readahead disabled, 1-tap zero-downtime RAM compact & ZRAM recompress, optional safe ZRAM customizer (`4–16 GB`, `lz4 / zstd / lzo-rle` with `lz4m` priority).
- **UFS 4.0 & F2FS Maintenance**: Smart `read_ahead_kb` (`256 / 128 KB`), `iostats=0`, WriteBooster preserved, safe FSTRIM + 6s F2FS GC burst, and 100% safe cache/crash-log + `pm art cleanup` orphaned ODEX cleaner.
- **Live Thermal Monitor & Instant Rollback**: Read-only temperature & clock cap indicator, optional Phantom Process Killer fix for Termux/chroot, and automatic factory snapshot rollback.

---

## 4 Optimization Profiles

| Kernel Parameter | Balanced *(Default)* | Multitask Max | Gaming Steady FPS | Stock Defaults |
| :--- | :---: | :---: | :---: | :---: |
| **MGLRU (`lru_gen`)** | `0x0007 · 1000 ms` | `0x0007 · 1500 ms` | `0x0007 · 1000 ms` | Factory Snapshot |
| **`vm.swappiness` *(≥10G / 8G / <8G)*** | `55 / 65 / 75` | `70 / 85 / 100` | `60 / 50` | Factory Snapshot |
| **`vm.vfs_cache_pressure`** | `50` | `45` | `60` | Factory Snapshot |
| **`dirty_ratio` / `dirty_bg`** | `15% / 3%` | `15% / 3%` | `20% / 5%` | Factory Snapshot |
| **`min_free` / `wm_scale`** | `24 MB / 64` | `16 MB / 48` | `32 MB / 96` | Factory Snapshot |
| **`compaction_proactiveness`** | **`0`** | **`0`** | **`0`** | Factory Snapshot |
| **Swap VMA Readahead** | `false` *(OFF)* | `false` *(OFF)* | `false` *(OFF)* | Factory Snapshot |
| **UFS Sched / UFS RA / `dm-*` RA** | `vkyber · 256 / 128 KB` | `vkyber · 256 / 128 KB` | `none · 256 / 256 KB` | Factory Snapshot |
| **F2FS `ram_thresh` / `iostats`** | `1 / 0` | `2 / 0` | `1 / 0` | Factory Snapshot |
| **`max_cached_processes` *(≥10G / 8G)*** | `128 / 96` | `160 / 128` | `48 / 32` | Cleared |
| **`CacheOomRanker`** | `true` *(ON)* | `true` *(ON)* | `true` *(ON)* | Cleared |

---

## Installation & Checksum

1. Download **[RAM_Storage_Optimizer_v2.6.3_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.6.3/RAM_Storage_Optimizer_v2.6.3_huyzxr.zip)**.
2. Flash in **KernelSU / APatch / Magisk** and reboot.
3. Open **WebUI** (use **WebUI-X** on Magisk) to enjoy the iOS Liquid Glass interface and OTA `update.json` notifications.

```text
SHA-256: 5184c6d632d8f075d8ed5615365340900d2f845e16146e76a31a8bc33302903d
```

---

## Author & Source

<table>
  <tr>
    <td align="center" width="110">
      <a href="https://github.com/huyzxr">
        <img src="https://github.com/huyzxr.png?size=160" width="84" height="84" alt="Avatar @huyzxr" />
      </a>
    </td>
    <td>
      <strong>Author:</strong> <a href="https://github.com/huyzxr"><strong>@huyzxr</strong></a> <em>(live avatar synced from GitHub)</em><br/>
      <strong>Source Code:</strong> <a href="https://github.com/huyzxr/RAM-Storage-Optimizer">github.com/huyzxr/RAM-Storage-Optimizer</a><br/>
      <strong>License:</strong> <a href="LICENSE">MIT License</a> · <strong>OTA:</strong> <a href="update.json"><code>update.json</code></a>
    </td>
  </tr>
</table>
