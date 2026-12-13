<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.4.1 iOS Liquid Glass Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=007aff&label=Phiên%20bản)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=34c759&label=Lượt%20tải)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![UI](https://img.shields.io/badge/WebUI-iOS%20Liquid%20Glass-5856d6?style=for-the-badge)](https://huyzxr.github.io/RAM-Storage-Optimizer/)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-af52de?style=for-the-badge&logo=linux&logoColor=white)](#tính-năng-nổi-bật)
  [![License](https://img.shields.io/badge/License-MIT-636366?style=for-the-badge)](LICENSE)

  <br/>

  **🇻🇳 Tiếng Việt** · **[🇺🇸 English](README_EN.md)** · **[🇨🇳 简体中文](README_ZH.md)** · **[🇷🇺 Русский](README_RU.md)**

  <br/>

  **[🌐 Trang Giới Thiệu & Demo WebUI iOS v2.4.1](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Tải Module (.zip) v2.4.1](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.4.1/RAM_Storage_Optimizer_v2.4.1_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Giới thiệu

**RAM & Storage Optimizer v2.4.1** là module root đa ngôn ngữ (**Tiếng Việt · English · 简体中文 · Русский**) dành cho **KernelSU / KernelSU Next / APatch / Magisk**, trang bị **WebUI phong cách iOS 18 / 26 Liquid Glass (hỗ trợ cả Sáng & Tối tự động)** và tối ưu sâu **RAM (MGLRU, ZRAM, giám sát RAM mở rộng UFS WB/ZHP)**, **Quản lý & Xóa biên dịch ART theo từng ứng dụng**, **UFS 4.0 / F2FS**, **TCP (`fq_codel`)** cùng **Gaming ổn định FPS chống bóp nhiệt** ở cấp độ nhân Linux (`GKI 6.1+`).

- **Mặc định tinh gọn (Best-Only Defaults)**: Chỉ bật sẵn những tinh chỉnh thuần lợi ích, không tốn thêm pin, không sinh thêm nhiệt.
- **Zero Daemon**: Ghi thông số lúc khởi động rồi thoát sạch, **0 tiến trình chạy nền**.
- **0% xung đột** khi dùng song song với module hiệu năng **[Snapdragon Perf & Game Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)** của `@huyzxr`.

---

## Mới trong v2.4.1 — Danh sách ứng dụng đã biên dịch ART & Xóa biên dịch riêng từng app

- **Quản lý ứng dụng đã biên dịch ART ngay trong WebUI**: Tự động quét mọi ứng dụng người dùng đã biên dịch AOT (`speed` / `speed-profile`), hiển thị **tên gói, chế độ, dung lượng `oat/` chính xác** (sắp xếp nặng nhất lên đầu) kèm **ô tìm kiếm & bộ lọc theo chế độ**.
- **Xóa biên dịch riêng từng ứng dụng + giữ nguyên nút Xóa tất cả**: Cho phép bấm **Xóa** ngay trên từng app tốn nhiều bộ nhớ (báo ngay số MB/GB giải phóng, 100% an toàn dữ liệu & không chạm app hệ thống) bên cạnh nút **Xóa hết biên dịch ART (Tất cả ứng dụng)**.
- **Hướng dẫn chọn chế độ ART (`speed-profile` vs `speed`)**: Giải thích chi tiết ngay trong WebUI (4 ngôn ngữ) ưu/nhược điểm và mức tốn dung lượng để dễ chọn.
- **Giám sát trực tiếp RAM mở rộng trên thẻ ZRAM**: Hiển thị chip **`UFS WB`** (trạng thái ghi xuống UFS + dung lượng thực tế đã ghi hoặc `Tắt (Thuần RAM)`), **`ZHP`** và **`Nén nền` (`zram_mcomp`)** cùng chi tiết `backing_dev` trong Kernel Inspector.
- **Cảnh báo tương thích & tối ưu tái nén `lz4m`**: Bổ sung hộp lưu ý 4 ngôn ngữ trong WebUI giúp tránh xung đột với *RAM mở rộng (Memory Fusion)*; ưu tiên tái nén **`lz4m` trước `zstd`** (nhẹ CPU hơn) khi người dùng chủ động bật Ghi đè ZRAM.
- **Nút 1 chạm Xóa biên dịch ART (Giải phóng bộ nhớ)**: Dùng lệnh chính chủ `pm delete-dexopt` (tự dự phòng `cmd package compile --reset`) + `pm art cleanup` cho toàn bộ ứng dụng người dùng kèm thanh tiến độ trực tiếp, nút Dừng và báo dung lượng vừa giải phóng (`+MB / +GB`) — **an toàn dữ liệu 100%**.

- **Tự động Sáng / Tối (`Auto / Light / Dark`)**: Tự theo chế độ giao diện của máy và có nút chuyển nhanh ngay trên thanh kính mờ nổi.
- **3 Vòng tròn giám sát kiểu Apple Widget**: Theo dõi trực tiếp `%` và dung lượng **RAM vật lý**, **ZRAM nén**, **Bộ nhớ `/data` F2FS** mượt mà.
- **Ngôn ngữ thiết kế iOS nguyên bản**: Danh sách **Inset Grouped** có đường kẻ mảnh, icon squircle sắc nét dạng SF Symbols, công tắc xanh lò xo iOS (`51×31px`), Segmented Control và 4 ô chế độ kiểu Control Center.
- **Giám sát Nhiệt độ & Cảnh báo Thermal Throttling**: Hiển thị trực tiếp nhiệt độ Pin / CPU / Vỏ máy, xung trần GPU (`1100 MHz`) và CPU X4.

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
- **Dọn cache & log rác an toàn**: Chỉ chạy `pm trim-caches`, dọn nội dung `Android/data/*/cache/`, xóa crash log (`tombstones`, `anr`, `dropbox`) và `pm art cleanup`. Tuyệt đối không xóa ảnh, video, đăng nhập, `code_cache` hay `Android/obb`.

### 3. Độ mượt hệ thống, TCP `fq_codel` & ART Compiler
- **TCP chống nghẽn (Bật mặc định)**: `tcp_slow_start_after_idle=0`, `tcp_fastopen=3`, `tcp_notsent_lowat` & `default_qdisc=fq_codel` giúp giảm bufferbloat và đỡ vọt ping khi mạng bận.
- **ART ARM64 Compiler chạy nền**: Hỗ trợ **Nhanh (`speed-profile`)**, **Tối đa (`speed`)** và **Xóa biên dịch ART (`pm delete-dexopt`)** kèm thanh tiến độ trực tiếp và nút Dừng:

| Chế độ ART | Cơ chế (Chuẩn Google AOSP) | Thời gian & Bộ nhớ | Ai nên dùng? |
| :--- | :--- | :---: | :--- |
| **`speed-profile`** *(Khuyên dùng)* | Chỉ biên dịch trước phần code bạn **hay dùng nhất** (giống Android tự chạy khi sạc đêm). | ~1–3 phút · **~0,3–1 GB** | **Đa số người dùng** — đạt ~90% độ mượt mà rất nhẹ bộ nhớ. |
| **`speed`** *(Nâng cao)* | Biên dịch **100% toàn bộ code** mọi app người dùng sang mã máy ARM64. | ~5–15 phút · **10–20 GB** | Chỉ khi ổ cứng **còn trống > 40 GB** và muốn tốc độ mở app tối đa. |
| **Xóa biên dịch ART** | Xóa tệp AOT (`.odex`/`.art`) của app người dùng, **100% an toàn dữ liệu**. | ~10–30 giây · **Giải phóng vài–20 GB** | Khi muốn lấy lại dung lượng sau khi chạy `speed`. |

> *Lưu ý:* Không bắt buộc phải bấm — Android vẫn tự chạy `speed-profile` khi bạn cắm sạc qua đêm. Khi chạy `speed-profile`, một số app chưa từng mở (chưa có hồ sơ `.prof`) hoặc app không có mã DEX sẽ giữ ở mức `verify` (chưa biên dịch), nên số app hiện trong danh sách *Ứng dụng đã biên dịch ART* (ví dụ `95/122`) ít hơn tổng số app là hoàn toàn bình thường.
- **CPU WALT Touch Boost / GPU KGSL / Animation Scale**: Tắt mặc định để tối đa hóa sự mát máy & ổn định FPS; có thể bật tùy chọn ngay trong WebUI.

---

## Bảng so sánh 4 chế độ tối ưu

| Tham số Kernel / Hệ thống | Cân bằng *(Mặc định)* | Đa nhiệm tối đa | Gaming Ổn định FPS | Mặc định gốc |
| :--- | :---: | :---: | :---: | :---: |
| **MGLRU (`lru_gen`)** | `0x0007 · 1000 ms` | `0x0007 · 1500 ms` | `0x0007 · 500 ms` | Theo máy gốc |
| **`vm.swappiness` / `vfs_cache`** | `80 / 80` | `130 / 65` | `40 / 100` | Theo máy gốc |
| **`min_free` / `wm_scale`** | `24 MB / 64` | `16 MB / 48` | `32 MB / 96` | Theo máy gốc |
| **`compaction_proactiveness`** | `10` | `15` | `0` | Theo máy gốc |
| **UFS Scheduler / Read-Ahead** | `vkyber · 256 KB` | `vkyber · 128 KB` | `none · 128 KB` | Theo máy gốc |
| **CPU WALT / GPU KGSL Boost** | Tắt mặc định *(Tùy chọn)* | Tắt mặc định *(Tùy chọn)* | Tắt mặc định *(Perf/Watt)* | Theo máy gốc |
| **TCP `slow_start` / `qdisc`** | `0 / fq_codel` | `0 / fq_codel` | `0 / fq_codel` | Theo máy gốc |
| **`max_cached_processes`** | `48` | `64` | `32` | Xóa ghi đè |

---

## Kiến trúc hệ thống

<div align="center">
  <img src="assets/architecture.svg" alt="RAM & Storage Optimizer Architecture" width="100%" />
</div>

---

## Cài đặt & Xác thực (Checksum)

1. Tải **[RAM_Storage_Optimizer_v2.4.1_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.4.1/RAM_Storage_Optimizer_v2.4.1_huyzxr.zip)**.
2. Flash trực tiếp trong **KernelSU / APatch / Magisk** rồi khởi động lại máy.
3. Mở **WebUI** để điều khiển bằng giao diện iOS Liquid Glass (trên Magisk dùng kèm **WebUI-X**).

```text
SHA-256: f0183f8b0ea9bee8a7730028a7cf34423debbf4ad86836793c46afb16824bb5c
```

---

## Tác giả & Giấy phép

- Phát triển bởi **[@huyzxr](https://github.com/huyzxr)** · Phát hành theo giấy phép **[MIT License](LICENSE)**.
