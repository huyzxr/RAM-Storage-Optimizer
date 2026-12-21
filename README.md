<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.6.0 iOS Liquid Glass Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=007aff&label=Phiên%20bản)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=34c759&label=Lượt%20tải)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![UI](https://img.shields.io/badge/WebUI-iOS%20Liquid%20Glass-5856d6?style=for-the-badge)](https://huyzxr.github.io/RAM-Storage-Optimizer/)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-af52de?style=for-the-badge&logo=linux&logoColor=white)](#tính-năng-nổi-bật)
  [![License](https://img.shields.io/badge/License-MIT-636366?style=for-the-badge)](LICENSE)

  <br/>

  **🇻🇳 Tiếng Việt** · **[🇺🇸 English](README_EN.md)** · **[🇨🇳 简体中文](README_ZH.md)** · **[🇷🇺 Русский](README_RU.md)**

  <br/>

  **[🌐 Trang Giới Thiệu & Demo WebUI iOS v2.6.0](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Tải Module (.zip) v2.6.0](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.6.0/RAM_Storage_Optimizer_v2.6.0_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Giới thiệu

**RAM & Storage Optimizer v2.6.0** là module root đa ngôn ngữ (**Tiếng Việt · English · 简体中文 · Русский**) dành cho **KernelSU / KernelSU Next / APatch / Magisk**, trang bị **WebUI phong cách iOS 18 / 26 Liquid Glass (hỗ trợ cả Sáng & Tối tự động)** và tập trung **100% thuần tối ưu RAM (MGLRU, Zero-Stall VM, CacheOomRanker, ZRAM, giám sát RAM mở rộng UFS WB/ZHP)** cùng **Bộ nhớ lưu trữ (UFS 4.0, F2FS GC/TRIM, dọn rác an toàn)** ở cấp độ nhân Linux (`GKI 6.1+`).

- **Thuần RAM & Bộ nhớ — 0 can thiệp ngoài phạm vi**: Không chạm vào CPU WALT, GPU KGSL, TCP mạng, Animation Scale hay biên dịch ART — tuyệt đối không gây nóng máy, hao pin hay xung đột ROM.
- **Zero Daemon**: Ghi thông số lúc khởi động rồi thoát sạch, **0 tiến trình chạy nền**.
- **0% xung đột** khi dùng song song với module hiệu năng **[Snapdragon Perf & Game Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)** của `@huyzxr`.

---

## Mới trong v2.6.0 — Chống Khựng Mở App, Thích Ứng Dung Lượng RAM & Thẻ Tác Giả Trực Tuyến

- **Loại bỏ khựng mở app & tự động thích ứng bậc RAM (`6 / 8 / ≥10 GB`)**:
  - Đặt **`vm.compaction_proactiveness=0`** trên mọi chế độ để chặn `kcompactd` khóa bộ nhớ đột ngột lúc mở app hoặc vuốt đa nhiệm.
  - Tinh chỉnh **`swappiness=55` *(≥10 GB)* / `vfs_cache_pressure=50` / `dirty=15/3%`** ở chế độ `Cân bằng` giúp giữ app nóng trực tiếp trên RAM vật lý và giữ nguyên cache APK/DEX.
  - Nâng **`dm-* read_ahead_kb=256 KB`** + tắt `add_random=0` tăng tốc Cold Start các ứng dụng nặng trên phân vùng `/data` mã hóa.
- **Bật `CacheOomRanker` (`use_oom_re_ranking=true`) & mở rộng `max_cached_processes` chuẩn Android 14–16**:
  - Mở rộng giới hạn app nền lên **`128`** *(Cân bằng)* / **`256`** *(Đa nhiệm)* trên máy ≥10 GB RAM (thay vì trần 48/64 cũ), kết hợp `CacheOomRanker` giữ đúng các app hay dùng để tăng mạnh tỷ lệ **Hot Start**.
- **Thẻ Tác giả GitHub (`@huyzxr`) & Mã nguồn ngay trong WebUI**:
  - Hiển thị **avatar GitHub đồng bộ thời gian thực**, hồ sơ tác giả `@huyzxr`, kho mã nguồn mở và phiên bản / giấy phép MIT ngay trong giao diện iOS Liquid Glass (đủ 4 ngôn ngữ `VI / EN / 中文 / RU`) cùng dòng theo dõi `CacheOomRanker` trong Kernel Inspector.

---

## Tính năng nổi bật

### 1. Tối ưu RAM & ZRAM thực thụ ở cấp Kernel
- **MGLRU (`lru_gen=0x0007`) + `min_ttl_ms`**: Thu hồi trang RAM thông minh trên Kernel 6.1, giảm khựng Direct Reclaim.
- **Tắt Swap VMA Readahead (`vma_ra_enabled=false`)**: Tránh giải nén thừa các trang lân cận khi đọc từ ZRAM.
- **Giải phóng & nén RAM 1 chạm (Zero-Downtime)**: `drop_caches=3` → `compact_memory=1` → `zram0/recompress` → `zram0/compact=1`.
- **Tùy chỉnh ZRAM an toàn (Tùy chọn)**: Mặc định giữ ZRAM gốc & ZHP/Memory Fusion của hãng; nếu bật tùy chỉnh (`4–16 GB`, `lz4` / `zstd` / `lzo-rle`), tự kiểm tra RAM trống an toàn trước khi thao tác và ưu tiên tái nén `lz4m` nhẹ CPU.
  > **Lưu ý cho máy RAM ≥ 12 GB (OriginOS / Memory Fusion):** Nên giữ **TẮT** *Nén bộ nhớ ứng dụng* (`zram_mcomp`). Nếu ưu tiên **Gaming đều FPS & thuần RAM**, có thể **TẮT** *RAM mở rộng* trong Cài đặt máy (rồi khởi động lại); nếu giữ **BẬT** *RAM mở rộng* để đa nhiệm 15–20 app / Linux chroot, hãy giữ **`Ghi đè ZRAM = TẮT`** trong module để không ngắt file đệm UFS `backing_dev`.

### 2. Bộ nhớ lưu trữ UFS 4.0 & F2FS + Dọn rác an toàn 100%
- Tinh chỉnh `read_ahead_kb` thông minh (`256 / 128 KB`), tắt `iostats` giảm tải CPU, giữ nguyên **UFS WriteBooster**.
- **FSTRIM & F2FS GC burst 6 giây** an toàn (luôn tự trả `gc_urgent=0` qua `trap`).
- **Dọn cache, log rác & tệp ODEX thừa an toàn**: Chỉ chạy `pm trim-caches`, dọn nội dung `Android/data/*/cache/`, xóa crash log (`tombstones`, `anr`, `dropbox`) và `pm art cleanup`. Tuyệt đối không xóa ảnh, video, đăng nhập, `code_cache` hay `Android/obb`.

### 3. Giám sát trực tiếp & Khôi phục 1 chạm
- **Giám sát Nhiệt độ & Xung nhịp**: Chỉ đọc cảm biến Pin / CPU / Vỏ máy, GPU Max và CPU X4 — hoàn toàn không can thiệp tần số.
- **Chống kill tiến trình nền (Phantom Procs — Tùy chọn)**: Gỡ giới hạn 32 tiến trình con Android cho Termux / Linux chroot.
- **Chụp thông số gốc tự động**: Tự lưu snapshot ngay lần đầu chạy và hoàn nguyên toàn bộ RAM, MGLRU, UFS, F2FS chỉ bằng 1 chạm.

---

## Bảng so sánh 4 chế độ tối ưu

| Tham số Kernel / Hệ thống | Cân bằng *(Mặc định)* | Đa nhiệm tối đa | Gaming Ổn định FPS | Mặc định gốc |
| :--- | :---: | :---: | :---: | :---: |
| **MGLRU (`lru_gen`)** | `0x0007 · 1000 ms` | `0x0007 · 1500 ms` | `0x0007 · 1000 ms` | Theo máy gốc |
| **`vm.swappiness` *(≥10G / 8G / <8G)*** | `55 / 65 / 75` | `90 / 105 / 115` | `30` | Theo máy gốc |
| **`vm.vfs_cache_pressure`** | `50` | `45` | `60` | Theo máy gốc |
| **`dirty_ratio` / `dirty_bg`** | `15% / 3%` | `15% / 3%` | `20% / 5%` | Theo máy gốc |
| **`min_free` / `wm_scale`** | `24 MB / 64` | `16 MB / 48` | `32 MB / 96` | Theo máy gốc |
| **`compaction_proactiveness`** | **`0`** | **`0`** | **`0`** | Theo máy gốc |
| **Swap VMA Readahead** | `false` *(Tắt)* | `false` *(Tắt)* | `false` *(Tắt)* | Theo máy gốc |
| **UFS Sched / UFS RA / `dm-*` RA** | `vkyber · 256 / 256 KB` | `vkyber · 256 / 256 KB` | `none · 256 / 256 KB` | Theo máy gốc |
| **F2FS `ram_thresh` / `iostats`** | `1 / 0` | `2 / 0` | `1 / 0` | Theo máy gốc |
| **`max_cached_processes` *(≥10G / 8G)*** | `128 / 96` | `256 / 160` | `48 / 32` | Xóa ghi đè |
| **`CacheOomRanker`** | `true` *(Bật)* | `true` *(Bật)* | `true` *(Bật)* | Xóa ghi đè |

---

## Kiến trúc hệ thống

<div align="center">
  <img src="assets/architecture.svg" alt="RAM & Storage Optimizer Architecture" width="100%" />
</div>

---

## Cài đặt & Xác thực (Checksum)

1. Tải **[RAM_Storage_Optimizer_v2.6.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.6.0/RAM_Storage_Optimizer_v2.6.0_huyzxr.zip)**.
2. Flash trực tiếp trong **KernelSU / APatch / Magisk** rồi khởi động lại máy.
3. Mở **WebUI** để điều khiển bằng giao diện iOS Liquid Glass (trên Magisk dùng kèm **WebUI-X**).

```text
SHA-256: c49dc4097d0e9af828b15616a3cc90f39d1ed23556a5c35d5b3e59bd253f86e8
```

---

## Tác giả & Mã nguồn

<table>
  <tr>
    <td align="center" width="110">
      <a href="https://github.com/huyzxr">
        <img src="https://github.com/huyzxr.png?size=160" width="84" height="84" alt="Avatar @huyzxr" />
      </a>
    </td>
    <td>
      <strong>Tác giả:</strong> <a href="https://github.com/huyzxr"><strong>@huyzxr</strong></a> <em>(avatar đồng bộ trực tiếp từ GitHub)</em><br/>
      <strong>Mã nguồn mở:</strong> <a href="https://github.com/huyzxr/RAM-Storage-Optimizer">github.com/huyzxr/RAM-Storage-Optimizer</a><br/>
      <strong>Giấy phép:</strong> <a href="LICENSE">MIT License</a> · <strong>OTA:</strong> <a href="update.json"><code>update.json</code></a>
    </td>
  </tr>
</table>
