<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=2563eb&label=Phiên%20bản)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=10b981&label=Lượt%20tải)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![Android](https://img.shields.io/badge/Android-14%20%E2%80%93%2016-3ddc84?style=for-the-badge&logo=android&logoColor=white)](#tương-thích)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-7c3aed?style=for-the-badge&logo=linux&logoColor=white)](#tính-năng-nổi-bật)
  [![License](https://img.shields.io/badge/License-MIT-475569?style=for-the-badge)](LICENSE)

  <br/>

  **🇻🇳 Tiếng Việt** · **[🇺🇸 English](README_EN.md)** · **[🇨🇳 简体中文](README_ZH.md)** · **[🇷🇺 Русский](README_RU.md)**

  <br/>

  **[🌐 Xem Trang Giới Thiệu & Demo WebUI v2.1.1](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Tải Module (.zip) v2.1.1](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.1.1/RAM_Storage_Optimizer_v2.1.1_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Giới thiệu

**RAM & Storage Optimizer v2.1.1** là module root đa ngôn ngữ (**Tiếng Việt · English · 简体中文 · Русский**) dành cho **KernelSU / KernelSU Next / APatch / Magisk** giúp tối ưu toàn diện **RAM**, **ZRAM**, **UFS 4.0 / F2FS** và **Độ mượt toàn hệ thống (CPU WALT, uclamp, GPU Adreno, ART Compiler, Hoạt ảnh mượt, Giảm độ trễ TCP)** ở cấp độ nhân Linux (`GKI 6.1+`) — **không placebo, không khóa xung gây nóng, không chạy daemon nền**.

Tất cả thông số đều được kiểm chứng trực tiếp trên **Snapdragon 8s Gen 3 (SM8635 / PD2352)** và tự động dò phần cứng động để chạy ổn định trên **OriginOS 5 (Android 15)**, **OriginOS 6 (Android 16)** cùng các máy Android 14–16 khác.

---

## Tính năng nổi bật

### 1. Tối ưu RAM & ZRAM thực thụ ở cấp Kernel
- **MGLRU (Multi-Gen LRU)**: Mở khóa `/sys/kernel/mm/lru_gen/enabled` (`0x0007`) kèm `min_ttl_ms` giảm `direct reclaim` và cải thiện hiệu suất `kswapd`.
- **Tắt Swap VMA Readahead (`vma_ra_enabled=false`)**: Loại bỏ giải nén thừa trang ZRAM lân cận.
- **Giải phóng & nén RAM tức thì (Zero-Downtime)**: `drop_caches=3` → `compact_memory=1` → `zram0/recompress` (`lz4m`/`zstd`) → `zram0/compact=1` không cần `swapoff`.
- **Tùy chỉnh ZRAM an toàn**: Mặc định giữ ZRAM gốc & ZHP/Memory Fusion của hãng; nếu bật tùy chỉnh (`4–16 GB`, `lz4` / `zstd` / `lzo-rle`), tự kiểm tra ngưỡng RAM an toàn và tạm dừng `zhpd`.

### 2. Tăng độ mượt toàn hệ thống *(Mới trong v2.0.0)*
- **CPU WALT Touch Boost & uclamp**: Tự dò bảng xung nhịp SoC để mở rộng Touch Boost lên cụm nhân lớn (`A720`) khi chạm màn hình, đặt `down_rate_limit_us` (`15–25 ms`) chống tụt xung giữa các khung hình 120Hz, tối ưu `sched_upmigrate/downmigrate`, tắt `sched_schedstats=0` và ưu tiên độ trễ `top-app` (`cpu.uclamp.latency_sensitive=1`).
- **GPU Adreno (KGSL)**: Tinh chỉnh `idle_timer` (`100–200 ms`) chống GPU ngủ sớm giữa nhịp cuộn/khung hình, đồng bộ bus RAM (`bus_split=0`) trong chế độ Gaming.
- **Biên dịch ứng dụng ART có thanh tiến độ**: Chạy nền `cmd package compile` theo 2 mức **Nhanh (`speed-profile`)** hoặc **Tối đa (`speed`)** cho toàn bộ ứng dụng người dùng ngay từ WebUI, mở app nhanh hơn 20–40%.
- **Tốc độ hoạt ảnh mượt (`Animation Scale`)**: Đổi nhanh `Gốc / 0.5x / 0.75x / 0.85x / 1.0x`.
- **Giảm độ trễ mạng TCP**: Tắt `tcp_slow_start_after_idle=0`, bật `tcp_fastopen=3`, tối ưu `tcp_low_latency`, `tcp_notsent_lowat` và ưu tiên `fq_codel` (nếu kernel hỗ trợ).

### 3. Tối ưu Bộ nhớ lưu trữ UFS 4.0 & F2FS + Dọn rác an toàn 100%
- Giảm `read_ahead_kb` chống khuếch đại đọc trên UFS (`256 / 128 KB`), tắt `iostats` thừa, giữ nguyên **UFS WriteBooster**.
- **FSTRIM & F2FS GC burst 6 giây** (có `trap` luôn trả `gc_urgent=0` an toàn).
- **Dọn cache & log rác an toàn**: Chỉ chạy `pm trim-caches`, xóa nội dung `Android/data/*/cache/`, xóa file crash/log trong `tombstones`, `anr`, `dropbox` và `pm art cleanup`. Tuyệt đối không xóa ảnh, video, đăng nhập, `code_cache` hay `Android/obb`.

---

## Bảng so sánh 4 chế độ tối ưu

| Tham số Kernel / Hệ thống | ⚖️ Cân bằng *(Mặc định)* | 🧩 Đa nhiệm tối đa | 🎮 Gaming & Phản hồi | ↩️ Mặc định gốc |
| :--- | :---: | :---: | :---: | :---: |
| **MGLRU (`lru_gen`)** | `0x0007 · 1000 ms` | `0x0007 · 1500 ms` | `0x0007 · 500 ms` | Theo máy gốc |
| **`vm.swappiness` / `vfs_cache`** | `80 / 80` | `130 / 65` | `40 / 100` | Theo máy gốc |
| **`min_free` / `wm_scale`** | `24 MB / 64` | `16 MB / 48` | `32 MB / 96` | Theo máy gốc |
| **UFS Scheduler / Read-Ahead** | `vkyber · 256 KB` | `vkyber · 128 KB` | `none · 128 KB` | Theo máy gốc |
| **CPU WALT `down_rate_limit`** | `15 / 15 / 12 ms` | `15 / 15 / 12 ms` | `25 / 25 / 20 ms` | Theo máy gốc |
| **WALT Touch Boost** | `2 cụm (100 ms)` | `2 cụm (110 ms)` | `3 cụm (120 ms)` | Theo máy gốc |
| **WALT `up / downmigrate`** | `68 90 90 / 60 80 80` | `68 90 90 / 60 80 80` | `60 82 82 / 52 72 72` | Theo máy gốc |
| **`schedstats` / `uclamp top-app`** | `0 / min 5%` | `0 / min 5%` | `0 / min 15%` | Theo máy gốc |
| **GPU Adreno `idle` / `bus_split`** | `120 ms / 1` | `100 ms / 1` | `200 ms / 0` | Theo máy gốc |
| **TCP `slow_start` / `notsent`** | `0 / 128 KB` | `0 / 256 KB` | `0 / 128 KB` | Theo máy gốc |
| **`max_cached_processes`** | `48` | `64` | `32` | Xóa ghi đè |

---

## Kiến trúc hệ thống

<div align="center">
  <img src="assets/architecture.svg" alt="RAM & Storage Optimizer Architecture" width="100%" />
</div>

---

## Tương thích & Cài đặt

| Môi trường | Trạng thái | Ghi chú |
| :--- | :---: | :--- |
| **OriginOS 6 (Android 16)** | ✅ Hoàn hảo | Đã đo đạc & kiểm chứng trực tiếp trên PD2352 (SD 8s Gen 3) |
| **OriginOS 5 (Android 15)** | ✅ Ổn định | Tương thích đầy đủ; giữ tắt *Ghi đè ZRAM* nếu bật Mở rộng RAM |
| **Android 14 – 16 (GKI 6.1+)** | ✅ Tương thích | Tự dò động `f2fs`, `sd*`, `ufshc`, `policy*`, `walt`, `kgsl`, `lru_gen` |
| **KernelSU / KSU Next / APatch** | ✅ Đầy đủ | WebUI + Action + Tự động cập nhật qua `updateJson` |
| **Magisk 27+** | ✅ Đầy đủ | Action + `updateJson` (dùng kèm **WebUI-X** để mở WebUI) |

### Cài đặt nhanh
1. Tải `RAM_Storage_Optimizer_v2.1.1_huyzxr.zip` tại **[Releases](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)** (hoặc bấm nút **Cập nhật** trực tiếp trong KernelSU / APatch / Magisk).
2. Flash file `.zip` và **khởi động lại máy**.
3. Mở **WebUI** để theo dõi trực tiếp, chọn chế độ, bật/tắt từng hạng mục tối ưu hoặc chạy **Biên dịch ART**.

---

## Tác giả & Giấy phép

- Phát triển bởi **[@huyzxr](https://github.com/huyzxr)**
- Giấy phép **[MIT License](LICENSE)**
