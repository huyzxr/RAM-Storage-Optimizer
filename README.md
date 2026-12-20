<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.5.0 iOS Liquid Glass Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=007aff&label=Phiên%20bản)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=34c759&label=Lượt%20tải)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![UI](https://img.shields.io/badge/WebUI-iOS%20Liquid%20Glass-5856d6?style=for-the-badge)](https://huyzxr.github.io/RAM-Storage-Optimizer/)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-af52de?style=for-the-badge&logo=linux&logoColor=white)](#tính-năng-nổi-bật)
  [![License](https://img.shields.io/badge/License-MIT-636366?style=for-the-badge)](LICENSE)

  <br/>

  **🇻🇳 Tiếng Việt** · **[🇺🇸 English](README_EN.md)** · **[🇨🇳 简体中文](README_ZH.md)** · **[🇷🇺 Русский](README_RU.md)**

  <br/>

  **[🌐 Trang Giới Thiệu & Demo WebUI iOS v2.5.0](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Tải Module (.zip) v2.5.0](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.5.0/RAM_Storage_Optimizer_v2.5.0_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Giới thiệu

**RAM & Storage Optimizer v2.5.0** là module root đa ngôn ngữ (**Tiếng Việt · English · 简体中文 · Русский**) dành cho **KernelSU / KernelSU Next / APatch / Magisk**, trang bị **WebUI phong cách iOS 18 / 26 Liquid Glass (hỗ trợ cả Sáng & Tối tự động)** và tập trung **100% thuần tối ưu RAM (MGLRU, ZRAM, giám sát RAM mở rộng UFS WB/ZHP)** cùng **Bộ nhớ lưu trữ (UFS 4.0, F2FS GC/TRIM, dọn rác an toàn)** ở cấp độ nhân Linux (`GKI 6.1+`).

- **Thuần RAM & Bộ nhớ — 0 can thiệp ngoài phạm vi**: Không chạm vào CPU WALT, GPU KGSL, TCP mạng, Animation Scale hay biên dịch ART — tuyệt đối không gây nóng máy, hao pin hay xung đột ROM.
- **Zero Daemon**: Ghi thông số lúc khởi động rồi thoát sạch, **0 tiến trình chạy nền**.
- **0% xung đột** khi dùng song song với module hiệu năng **[Snapdragon Perf & Game Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)** của `@huyzxr`.

---

## Mới trong v2.5.0 — Phiên bản tinh gọn thuần RAM & Bộ nhớ

- **Gỡ bỏ hoàn toàn mục "Tăng độ mượt hệ thống"**: Xóa sạch CPU WALT Touch Boost & uclamp, `sched_schedstats`, GPU Adreno KGSL, TCP `fq_codel`, Animation Scale và bộ công cụ Biên dịch / Quản lý ART khỏi cả lõi engine lẫn WebUI (giảm dung lượng gói `.zip` từ ~67 KB xuống **47 KB**).
- **Tự động dọn cấu hình cũ khi nâng cấp**: Nếu nâng cấp từ bản `< 2.5.0`, trình cài đặt tự xóa các khóa cũ (`CPU_OPT`, `GPU_OPT`, `NET_OPT`, `ANIM_SCALE`), hoàn nguyên hoạt ảnh về mặc định gốc nếu từng chỉnh, đồng thời giữ trọn Profile, ZRAM và ngôn ngữ của bạn.
- **Giữ nguyên các tính năng cốt lõi mạnh nhất**:
  - **Tự động Sáng / Tối (`Auto / Light / Dark`)** & **3 Vòng tròn giám sát kiểu Apple Widget** cho **RAM vật lý**, **ZRAM nén**, **Bộ nhớ `/data` F2FS**.
  - **Giám sát trực tiếp RAM mở rộng trên thẻ ZRAM**: Hiển thị chip **`UFS WB`** (trạng thái ghi xuống UFS + dung lượng thực tế hoặc `Tắt (Thuần RAM)`), **`ZHP`** và **`Nén nền` (`zram_mcomp`)** cùng `lz4m` priority khi bật Ghi đè ZRAM.
  - **Giám sát Nhiệt độ & Trạng thái xung nhịp (chỉ đọc cảm biến)**: Hiển thị trực tiếp nhiệt độ Pin / CPU / Vỏ máy, xung trần GPU và CPU X4 để theo dõi thermal throttling.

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
| **MGLRU (`lru_gen`)** | `0x0007 · 1000 ms` | `0x0007 · 1500 ms` | `0x0007 · 500 ms` | Theo máy gốc |
| **`vm.swappiness` / `vfs_cache`** | `80 / 80` | `130 / 65` | `40 / 100` | Theo máy gốc |
| **`min_free` / `wm_scale`** | `24 MB / 64` | `16 MB / 48` | `32 MB / 96` | Theo máy gốc |
| **`compaction_proactiveness`** | `10` | `15` | `0` | Theo máy gốc |
| **Swap VMA Readahead** | `false` *(Tắt)* | `false` *(Tắt)* | `false` *(Tắt)* | Theo máy gốc |
| **UFS Scheduler / Read-Ahead** | `vkyber · 256 KB` | `vkyber · 128 KB` | `none · 128 KB` | Theo máy gốc |
| **F2FS `ram_thresh` / `iostats`** | `1 / 0` | `2 / 0` | `1 / 0` | Theo máy gốc |
| **`max_cached_processes`** | `48` | `64` | `32` | Xóa ghi đè |

---

## Kiến trúc hệ thống

<div align="center">
  <img src="assets/architecture.svg" alt="RAM & Storage Optimizer Architecture" width="100%" />
</div>

---

## Cài đặt & Xác thực (Checksum)

1. Tải **[RAM_Storage_Optimizer_v2.5.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.5.0/RAM_Storage_Optimizer_v2.5.0_huyzxr.zip)**.
2. Flash trực tiếp trong **KernelSU / APatch / Magisk** rồi khởi động lại máy.
3. Mở **WebUI** để điều khiển bằng giao diện iOS Liquid Glass (trên Magisk dùng kèm **WebUI-X**).

```text
SHA-256: 0ab09818902930931b64de43132ad0fa943d78406622b9efd15d789e8c6833af
```

---

## Tác giả & Giấy phép

- Phát triển bởi **[@huyzxr](https://github.com/huyzxr)** · Phát hành theo giấy phép **[MIT License](LICENSE)**.
