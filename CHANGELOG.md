# Changelog — RAM & Storage Optimizer

## v1.0.0 (2026-12-10)
- **Phát hành đầu tiên** bởi `@huyzxr`.
- **Tối ưu RAM cấp Kernel**:
  - Kích hoạt **MGLRU (Multi-Gen LRU)** trên Linux GKI 6.1+ kèm `min_ttl_ms` theo chế độ.
  - Tinh chỉnh VM (`swappiness`, `vfs_cache_pressure`, `min_free_kbytes`, `watermark_scale_factor`, `compaction_proactiveness`, `dirty_*`, `stat_interval`).
  - Tắt `swap/vma_ra_enabled` giảm độ trễ giải nén ZRAM thừa.
  - Hỗ trợ **Giải phóng & nén RAM sống** (`drop_caches`, `compact_memory`, `zram0/compact`, `zram0/recompress` với `lz4m`/`zstd`) không cần `swapoff`.
  - Hỗ trợ tùy chỉnh ZRAM thủ công (`4–16 GB`, `lz4` / `zstd` / `lzo-rle`) có kiểm tra ngưỡng RAM an toàn và tự tạm dừng `zhpd`.
- **Tối ưu Bộ nhớ lưu trữ (UFS 4.0 & F2FS)**:
  - Tối ưu `read_ahead_kb`, `nr_requests`, I/O scheduler (`vkyber`/`kyber`/`mq-deadline`/`none`), tắt `iostats` trên block & F2FS, giữ nguyên UFS WriteBooster.
  - Công cụ **FSTRIM & F2FS GC burst 6 giây** (tự khôi phục `gc_urgent=0` bằng `trap`).
  - Dọn cache ứng dụng & log crash hệ thống an toàn 100% (`pm trim-caches`, cache ngoài, `tombstones`/`anr`/`dropbox`, `pm art cleanup`).
- **4 chế độ linh hoạt**: Cân bằng (mặc định), Đa nhiệm tối đa, Gaming & Phản hồi, Mặc định gốc (khôi phục từ `stock_snapshot.conf`).
- **WebUI tiếng Việt** (KernelSU / APatch / WebUI-X) + nút **Action 1 chạm** + **Zero Daemon** (0% hao pin nền).
- Tương thích **OriginOS 5 (Android 15)**, **OriginOS 6 (Android 16)** và các thiết bị Android 14–16 GKI 6.1+.
