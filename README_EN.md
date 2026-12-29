<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.7.0 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ Download v2.7.0 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.7.0/RAM_Storage_Optimizer_v2.7.0_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Overview

**RAM & Storage Optimizer v2.7.0** is a 4-language (**VI · EN · 中文 · RU**) root module for **KernelSU / KernelSU Next / APatch / Magisk**, featuring an **iOS 18 / 26 Liquid Glass WebUI (Auto Light / Dark)**. It focuses only on Linux `GKI 6.1+` tuning for **RAM (free RAM kept ready for the UI, swappiness set where the apps really are, ZRAM, live UFS WB/ZHP monitor)** and **Storage (F2FS cleanup, TRIM, safe cache cleaner)**.

- **Only changes with a reason**: MGLRU, THP, the I/O scheduler and read-ahead stay at the phone's own values. Every value is read back after writing to make sure the system accepted it.
- **Pure RAM & Storage**: Never touches CPU WALT, GPU KGSL, TCP network, Animation Scale, or ART app compilation.
- **Zero Daemon**: Applies parameters on boot and exits cleanly — **0 background processes**.
- **0% Conflict Companion**: Pairs seamlessly with **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)**.

---

## What's New in v2.7.0 — Core Fixes, Only Changes With a Reason

- **Swappiness now reaches the apps**: older versions wrote `vm.swappiness`, but Android puts apps into `/dev/memcg/apps/*` groups with a value of their own. Multitask now sets the app groups directly.
- **More free RAM kept ready**: `watermark_scale_factor` is `150 / 120 / 200` (Balanced / Multitask / Gaming), meant to let the UI wait less often for memory to be freed. "Available RAM" therefore reads about 0.3–0.4 GB lower on a 12 GB phone; that part is held in reserve, not lost.
- **Back to the vendor's values**: MGLRU, THP, read-ahead and the I/O queue. MGLRU can still be turned on in the WebUI.
- **No more false "OK"**: the WebUI names every value the system refused.
- **More accurate restore**: stock values are saved again at every kernel boot, and uninstalling puts back exactly what the module changed.
- **Safer custom ZRAM, F2FS cleanup and cache cleaner**: if a new ZRAM cannot be set up, the previous one comes back; F2FS cleanup runs up to 45 s and stops early when done; only cache files older than 1 day are deleted.
- **Counts how often the UI had to wait for RAM** (≥16 ms, ≥33 ms), shown under the profile picker so you can compare profiles yourself *(needs a kernel with this counter, such as vivo / iQOO)*.
- Removed two switches that did nothing: `CacheOomRanker` and Swap VMA Readahead.

> Tested in simulation for phones with 6–24 GB of RAM, and as a dry run (print only, nothing written) on a V2352A. How much it reduces stalls compared with v2.6.3 has not been measured yet.

## What's New in v2.6.3 — Lighter WebUI & Per-Feature Switches

- **Switches do one thing and say so**: toggling a feature applies only that feature instead of re-applying the whole profile.
- **Lighter WebUI**: status reads are about 3x faster (`517 → 173 ms`, `409 → 111` processes per read, measured on Snapdragon 8s Gen 3), auto-refresh runs every 10 s and waits while you scroll, and the blur effects that had to be redrawn on scroll are gone.
- **Automatic retry & visible errors**: SukiSU Nova silently drops commands sent too early while the page opens; the WebUI resends them after about 1 s.
- **KernelSU / APatch**: switches to `ksu.spawn` when `ksu.exec` is found to block the page *(tested in simulation only, not on a real device)*.

Older versions: see the [CHANGELOG](CHANGELOG.md).

---

## Key Features

- **Kernel Memory**: Free-RAM watermarks that never go below stock, swappiness for the app groups (launcher, SystemUI, `system_server` and camera keep the stock value), optional MGLRU, 1-tap ZRAM recompress & compact, optional safe ZRAM customizer (`4–16 GB`, `lz4 / zstd / lzo-rle`).
- **UFS & F2FS Maintenance**: F2FS cleanup up to 45 s with early stop, TRIM, selectable I/O scheduler, WriteBooster and read-ahead left as they are, cleaner for app cache and crash logs older than 1 day, `pm art cleanup` for orphaned ODEX files.
- **Live Monitor & Instant Rollback**: Read-only temperature & clock cap indicator, stall counter *(vivo / iQOO kernels)*, optional Phantom Process Killer fix for Termux/chroot, and stock values saved at every kernel boot for a 1-tap rollback.

---

## 4 Optimization Profiles

| Kernel / System Parameter | Balanced *(Default)* | Multitask Max | Gaming | Stock Defaults |
| :--- | :---: | :---: | :---: | :---: |
| **`watermark_scale_factor`** ¹ | `150` | `120` | `200` | Stock |
| **`min_free_kbytes`** ¹ | `24 MB` | Stock | `32 MB` | Stock |
| **App-group swappiness** | Stock | `130` | Stock | Stock |
| **`max_cached_processes` *(≥10G / 8G / <8G)*** ¹ | `128 / 96 / 64` | `160 / 128 / 96` | Stock | Stock |
| **`vfs_cache_pressure`** | `50` | `50` | `50` | Stock |
| **`dirty_ratio` / `dirty_bg`** | `15% / 3%` | `15% / 3%` | `20% / 5%` | Stock |
| **`dirty_expire` / `writeback`** | `3 s / 5 s` | `3 s / 5 s` | `5 s / 10 s` | Stock |
| **MGLRU, I/O scheduler** | Stock *(selectable)* | Stock *(selectable)* | Stock *(selectable)* | Stock |
| **THP, read-ahead, I/O queue** | Untouched | Untouched | Untouched | Untouched |

¹ *Only ever raised, never set below the phone's stock value. On phones with a lot of RAM, `watermark_scale_factor` is lowered so the reserve stays within about 560 MB.*

---

## Installation & Checksum

1. Download **[RAM_Storage_Optimizer_v2.7.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.7.0/RAM_Storage_Optimizer_v2.7.0_huyzxr.zip)**.
2. Flash in **KernelSU / APatch / Magisk** and reboot.
3. Open **WebUI** (use **WebUI-X** on Magisk) to enjoy the iOS Liquid Glass interface and OTA `update.json` notifications.

```text
SHA-256: 5964c3e3034050a1b4ccf82ee358e816996a0891d28be6cd747a7680472c5975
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
