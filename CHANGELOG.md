# Changelog — RAM & Storage Optimizer

## v2.0.0 (2026-12-10) — Bản nâng cấp Toàn Diện Độ Mượt
- **CPU WALT Scheduler & Touch Boost** *(tự dò động cụm nhân & bảng xung nhịp SoC)*:
  - Bổ sung Touch Boost lên cụm nhân lớn (`policy3` Cortex-A720 ở Cân bằng/Đa nhiệm và cả 3 cụm ở Gaming) thay vì chỉ 1 nhân nhỏ gốc.
  - Tinh chỉnh `down_rate_limit_us` (`15–25 ms`) giữ xung ổn định giữa các nhịp cuộn 120Hz, hạ `hispeed_load` và tối ưu `sched_upmigrate / sched_downmigrate` theo đúng ràng buộc kernel.
  - Tắt `/proc/sys/kernel/sched_schedstats` (`0`) giảm overhead chuyển ngữ cảnh CPU.
  - Bật `cpu.uclamp.latency_sensitive=1` & nâng nhẹ `cpu.uclamp.min` cho `top-app`.
- **Tối ưu GPU Adreno (KGSL)**:
  - Tinh chỉnh `idle_timer` (`120 ms` Cân bằng / `100 ms` Đa nhiệm / `200 ms` Gaming) chống GPU ngủ sớm giữa nhịp cuộn/khung hình và đồng bộ bus RAM (`bus_split=0`) khi Gaming.
- **Biên dịch ứng dụng ART có tiến độ trực tiếp**:
  - Hỗ trợ 2 chế độ: **Nhanh (`speed-profile`)** và **Tối đa (`speed`)** cho toàn bộ ứng dụng người dùng, chạy nền kèm thanh tiến độ + tên package + nút **Dừng** ngay trong WebUI.
- **Tốc độ hoạt ảnh mượt (`Animation Scale`)**:
  - Chọn nhanh `Gốc / 0.5x / 0.75x / 0.85x (mặc định v2) / 1.0x` ngay trong WebUI.
- **Giảm độ trễ mạng TCP**:
  - Tắt `tcp_slow_start_after_idle=0`, bật `tcp_fastopen=3`, tinh chỉnh `tcp_low_latency`, `tcp_notsent_lowat` (chống bufferbloat) và ưu tiên `fq_codel` nếu kernel hỗ trợ.
- **Nâng cấp sao lưu thông số gốc (`SNAP_VER=2`)**:
  - Tự bổ sung sao lưu gốc CPU/GPU/TCP/Anim khi nâng cấp từ v1.0.0; giữ nguyên cấu hình cũ và khôi phục hoàn hảo khi chọn *Mặc định gốc* hoặc gỡ module.

## v1.0.0 (2026-12-10)
- Phát hành đầu tiên bởi `@huyzxr`: MGLRU (`0x0007`), VM tuning, ZRAM Compact/Recompress & Customizer an toàn, UFS 4.0 & F2FS GC/TRIM, dọn cache/log an toàn, 4 chế độ tối ưu, WebUI tiếng Việt & nút Action 1 chạm.
