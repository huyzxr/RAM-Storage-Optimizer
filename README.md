<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=2563eb&label=Phiên%20bản)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=10b981&label=Lượt%20tải)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![Android](https://img.shields.io/badge/Android-14%20%E2%80%93%2016-3ddc84?style=for-the-badge&logo=android&logoColor=white)](#tương-thích)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-7c3aed?style=for-the-badge&logo=linux&logoColor=white)](#tính-năng-nổi-bật)
  [![License](https://img.shields.io/badge/License-MIT-475569?style=for-the-badge)](LICENSE)

  <br/>

  **[🌐 Xem Trang Giới Thiệu & Demo WebUI](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Tải Module (.zip) v1.0.0](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v1.0.0/RAM_Storage_Optimizer_v1.0.0_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Giới thiệu

**RAM & Storage Optimizer** là module root dành cho **KernelSU / KernelSU Next / APatch / Magisk** giúp tối ưu **RAM**, **ZRAM**, **UFS 4.0** và **F2FS** ở cấp độ nhân Linux (`GKI 6.1+`) theo hướng **thực chất — không placebo — không chạy daemon nền**.

Module được tinh chỉnh dựa trên đo đạc trực tiếp trên thiết bị **Snapdragon 8s Gen 3 (SM8635 / PD2352)**, nhưng tự động dò phần cứng & sysfs động để tương thích tốt trên **OriginOS 5 (Android 15)**, **OriginOS 6 (Android 16)** và các thiết bị Android 14–16 khác.

---

## Tính năng nổi bật

### 1. Tối ưu RAM & ZRAM thực thụ ở cấp Kernel
- **MGLRU (Multi-Gen LRU)**: Mở khóa `/sys/kernel/mm/lru_gen/enabled` (`0x0007`) kèm `min_ttl_ms` theo chế độ để bảo vệ tập trang đang hoạt động, giảm `direct reclaim` và cải thiện hiệu suất `kswapd`.
- **Tắt Swap VMA Readahead (`vma_ra_enabled=false`)**: Loại bỏ giải nén thừa các trang ZRAM lân cận không được yêu cầu.
- **Giải phóng & nén RAM tức thì (Zero-Downtime)**: Kết hợp `sync` → `drop_caches=3` → `compact_memory=1` → `zram0/recompress` (`type=huge`, `type=idle` với `lz4m`/`zstd`) → `zram0/compact=1` mà không cần `swapoff`.
- **Tùy chỉnh ZRAM an toàn (tùy chọn)**: Mặc định giữ nguyên ZRAM gốc & ZHP/Memory Fusion của hãng. Nếu bật ghi đè (`4–16 GB`, `lz4` / `zstd` / `lzo-rle`), module luôn kiểm tra `MemAvailable > SwapUsed + 1 GB` trước khi `swapoff` và tự tạm dừng/bật lại `zhpd`.

### 2. Tối ưu Bộ nhớ lưu trữ UFS 4.0 & F2FS
- **Chống khuếch đại đọc (Read Amplification)**: Giảm `read_ahead_kb` trên block UFS (`sda..sdg`) từ `1024 KB` xuống `256 KB` / `128 KB` và `dm-*` xuống `128 KB`.
- **Tối ưu I/O & giữ WriteBooster**: Tắt `iostats` trên block UFS & `f2fs/iostat_enable`, điều chỉnh `nr_requests` và scheduler (`vkyber`/`kyber`/`mq-deadline`/`none`), giữ nguyên UFS WriteBooster (`wb_on=1`).
- **FSTRIM & F2FS GC burst có giới hạn**: Chạy `sm fstrim` (fallback `fstrim /data`) kết hợp F2FS `gc_urgent` trong tối đa 6 giây kèm `trap` luôn khôi phục `gc_urgent=0`.
- **Dọn cache & log rác an toàn 100%**: Sử dụng `pm trim-caches`, dọn cache ngoài `Android/data/*/cache`, xóa `tombstones`/`anr`/`dropbox` và `pm art cleanup`. Tuyệt đối **không** xóa ảnh, video, tin nhắn, tài khoản hay dữ liệu ứng dụng.

### 3. WebUI Tiếng Việt + Nút Action 1 chạm + Zero Daemon
- **WebUI trực quan** chạy ngay trong KernelSU / APatch / WebUI-X (hỗ trợ Dark/Light tự động): giám sát RAM, ZRAM, F2FS, UFS theo thời gian thực, chuyển 4 chế độ tức thì, bật/tắt MGLRU, chống kill Phantom Processes (hữu ích cho Termux/chroot), xem toàn bộ thông số kernel & nhật ký.
- **Nút Action 1 chạm**: Chạy nhanh toàn diện `Đồng bộ profile → Giải phóng & nén RAM → Dọn cache/log → FSTRIM & F2FS GC`.
- **Zero Daemon**: `service.sh` áp dụng thông số sau khi hệ thống boot ổn định rồi thoát hẳn (**0 KB RAM nền, 0% hao pin**).
- **Tự động sao lưu thông số gốc**: Chụp `stock_snapshot.conf` vào lần khởi động đầu tiên để chế độ **Mặc định gốc** và `uninstall.sh` khôi phục chính xác nguyên trạng của máy.

---

## Bảng so sánh 4 chế độ tối ưu

| Tham số Kernel / Hệ thống | ⚖️ Cân bằng *(Mặc định)* | 🧩 Đa nhiệm tối đa | 🎮 Gaming & Phản hồi | ↩️ Mặc định gốc |
| :--- | :---: | :---: | :---: | :---: |
| **MGLRU (`lru_gen/enabled`)** | `0x0007` | `0x0007` | `0x0007` | Theo máy gốc |
| **MGLRU `min_ttl_ms`** | `1000 ms` | `1500 ms` | `500 ms` | Theo máy gốc |
| **`vm.swappiness`** | `80` | `130` | `40` | Theo máy gốc |
| **`vm.vfs_cache_pressure`** | `80` | `65` | `100` | Theo máy gốc |
| **`vm.min_free_kbytes`** | `24576 KB` | `16384 KB` | `32768 KB` | Theo máy gốc |
| **`vm.watermark_scale_factor`** | `64` | `48` | `96` | Theo máy gốc |
| **`vm.compaction_proactiveness`** | `10` | `15` | `0` | Theo máy gốc |
| **`swap/vma_ra_enabled`** | `false` | `false` | `false` | Theo máy gốc |
| **UFS Scheduler (`sd*`)** | `vkyber` | `vkyber` | `none` | Theo máy gốc |
| **UFS / `dm-*` `read_ahead_kb`** | `256 / 128 KB` | `128 / 128 KB` | `128 / 128 KB` | Theo máy gốc |
| **`max_cached_processes`** | `48` | `64` | `32` | Xóa ghi đè |

---

## Kiến trúc hệ thống

<div align="center">
  <img src="assets/architecture.svg" alt="RAM & Storage Optimizer Architecture" width="100%" />
</div>

---

## Tương thích

| Môi trường | Trạng thái | Ghi chú |
| :--- | :---: | :--- |
| **OriginOS 6 (Android 16)** | ✅ Hoàn hảo | Đã đo đạc & kiểm chứng trực tiếp trên PD2352 (SD 8s Gen 3) |
| **OriginOS 5 (Android 15)** | ✅ Ổn định | Tương thích đầy đủ; giữ tắt *Ghi đè ZRAM* nếu bật Mở rộng RAM |
| **Android 14 – 16 (GKI 6.1+)** | ✅ Tương thích | Tự dò động `f2fs`, `sd*`, `ufshc`, `zram0`, `lru_gen` |
| **KernelSU / KSU Next / APatch** | ✅ Đầy đủ | Hỗ trợ sẵn WebUI + Action + Cập nhật tự động (`updateJson`) |
| **Magisk 27+** | ✅ Đầy đủ | Hỗ trợ Action + Cập nhật tự động; dùng thêm **WebUI-X** để mở WebUI |

---

## Hướng dẫn cài đặt

1. Tải bản mới nhất tại **[Releases](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)**: `RAM_Storage_Optimizer_v1.0.0_huyzxr.zip`.
2. Mở **KernelSU / APatch / Magisk Manager** → **Modules** → **Cài đặt từ bộ nhớ** → chọn file `.zip`.
3. **Khởi động lại thiết bị**.
4. Mở **WebUI** của module để theo dõi thông số trực tiếp, đổi chế độ hoặc dùng các nút tối ưu 1 chạm.

### Tự đóng gói từ mã nguồn

```bash
git clone https://github.com/huyzxr/RAM-Storage-Optimizer.git
cd RAM-Storage-Optimizer
./build.sh
# File đầu ra: dist/RAM_Storage_Optimizer_v1.0.0_huyzxr.zip
```

---

## Tác giả & Giấy phép

- Phát triển bởi **[@huyzxr](https://github.com/huyzxr)**
- Phát hành theo giấy phép **[MIT License](LICENSE)**
