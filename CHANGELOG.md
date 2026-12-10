# Changelog — RAM & Storage Optimizer

## v2.1.1 (2026-12-10) — Thêm Tiếng Nga (VI / EN / 中文 / RU)
- **Bổ sung đầy đủ tiếng Nga (`Русский / RU`)** trên toàn bộ hệ thống:
  - **WebUI**: Nút chuyển nhanh 4 ngôn ngữ `VI | EN | 中文 | RU` + tự nhận ngôn ngữ máy (`ru`).
  - **Installer (`customize.sh`), nút `Action` & Engine (`ramopt.sh`)**: Hỗ trợ phản hồi tiếng Nga đầy đủ (`LANG_UI=ru`).
  - **Trang GitHub Pages & Tài liệu**: Bổ sung nút `RU` trên GitHub Pages (đồng bộ trực tiếp khung WebUI Demo) và tài liệu `README_RU.md`.

## v2.1.0 (2026-12-10) — Multi-Language Edition (VI / EN / 中文)
- **Đa ngôn ngữ toàn diện (Tiếng Việt · English · 简体中文)**:
  - **WebUI**: Tự động nhận diện ngôn ngữ hệ thống và hỗ trợ chuyển đổi tức thì `VI | EN | 中文` ngay trên góc trên mà không cần tải lại trang.
  - **Installer (`customize.sh`), nút `Action` & Engine (`ramopt.sh`)**: Tự động hiển thị thông báo theo ngôn ngữ hệ thống hoặc ngôn ngữ người dùng đã chọn trong WebUI (`LANG_UI`).
  - **Trang GitHub Pages & Tài liệu**: Hỗ trợ chuyển đổi `VI | EN | 中文` đồng bộ trực tiếp cả khung xem thử WebUI, kèm `README.md`, `README_EN.md` và `README_ZH.md`.

## v2.0.0 (2026-12-10) — Full Smoothness Upgrade
- **CPU WALT Scheduler & Touch Boost**: Tự dò động cụm nhân & bảng tần số SoC, mở rộng Touch Boost sang cụm nhân lớn, đặt `down_rate_limit_us` (`15–25 ms`), tắt `sched_schedstats=0`, ưu tiên `top-app uclamp`.
- **GPU Adreno (KGSL)**: Nâng `idle_timer` (`100–200 ms`) và đồng bộ bus RAM (`bus_split=0`) trong Gaming.
- **ART App Compiler**: Biên dịch nền `speed-profile` / `speed` kèm thanh tiến độ trực tiếp và nút Dừng.
- **Tốc độ hoạt ảnh mượt (`Animation Scale`)** & **Giảm độ trễ mạng TCP** (`tcp_slow_start_after_idle=0`, `TFO=3`, `notsent_lowat`, `fq_codel`).

## v1.0.0 (2026-12-10)
- Phát hành đầu tiên bởi `@huyzxr`: MGLRU (`0x0007`), VM tuning, ZRAM Compact/Recompress & Customizer an toàn, UFS 4.0 & F2FS GC/TRIM, dọn cache/log an toàn, 4 chế độ tối ưu & Zero Daemon.
