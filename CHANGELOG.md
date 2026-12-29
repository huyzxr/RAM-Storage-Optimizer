# Changelog — RAM & Storage Optimizer

## v2.7.0 (2026-12-29) — Sửa lỗi lõi & chỉ đổi những gì có lý do
Số liệu dưới đây đọc trên V2352A (iQOO, Snapdragon 8s Gen 3, 12 GB, OriginOS 6, kernel 6.1.145). Bản này đã thử bằng mô phỏng cho máy 6–24 GB RAM và chạy khô (chỉ in ra, không ghi) trên V2352A. Mức giảm khựng so với v2.6.3 chưa được đo.

**Lỗi đã sửa**
- **swappiness không tới được app**: bản cũ ghi `vm.swappiness`, nhưng Android xếp app vào các nhóm `/dev/memcg/apps/*` có mức riêng (đều là 100), còn nhóm gốc gần như trống. Nay đặt đúng cho nhóm app (trừ Launcher, SystemUI, system_server và camera).
- **MGLRU bị bật mặc định**: máy gốc tắt. Trên kernel vivo, đoạn cho luồng giao diện thoát việc dọn RAM sau 1 ms chỉ có ở cách quản lý RAM gốc, MGLRU không có. Nay mặc định theo máy.
- **THP bị đổi mà không lưu gốc**: hãng đặt `always`, bản cũ ghi đè thành `madvise` và không trả lại kể cả khi chọn Mặc định gốc hay gỡ module.
- **Đọc trước (read-ahead) và hàng đợi I/O bị hạ thấp hơn gốc** (dm 256 → 128 KB, UFS 1024 → 256 KB) khi chưa có số đo nào ủng hộ. Nay để nguyên theo máy.
- **Bản lưu thông số gốc** chỉ chụp một lần trong đời máy và điền số cứng khi thiếu. Nay chụp lại mỗi lần kernel khởi động, không lưu nhầm sau khởi động mềm, và không đoán khi không biết.
- **Hai công tắc không có tác dụng** đã bỏ: CacheOomRanker (Android 16 không gọi tới) và VMA read-ahead (vô nghĩa khi `page-cluster` = 0).
- **Báo "OK" khi hệ thống không nhận**: nay mỗi giá trị được đọc lại sau khi ghi, mục nào không nhận thì báo tên.
- **`max_cached_processes` bị máy chủ Google ghi đè** và có lúc bị hạ thấp hơn mức của máy: nay chỉ nâng, và dùng `override` nên giữ được.
- **Gom F2FS cố định 6 giây**: nay tối đa 45 giây, dừng sớm khi không gom thêm được, đo lại sau khi F2FS ghi điểm kiểm tra; bị ngắt giữa chừng thì lần sau tự tắt chế độ gom gấp. TRIM chạy ngầm nên chỉ báo là đã yêu cầu.
- **Dọn cache xóa cả file vừa tạo**: nay chỉ xóa file cũ hơn 1 ngày; nút tối ưu nhanh chỉ đụng cache app khi bộ nhớ trống dưới 10%.
- **ZRAM riêng**: kiểm tra lại qua `/proc/swaps`; không dựng được thì dựng lại như cũ thay vì để máy chạy không có ZRAM.
- **Gỡ module**: trước đây chạy lúc Android chưa lên nên cài đặt Android không được trả; nay chờ hệ thống lên rồi trả, và chỉ trả đúng những gì module đã đổi.
- Máy 8 GB bị tính thành 7 GB nên xếp nhầm nhóm; WebUI ghi máy 12 GB là "11 GB RAM".

**Thay đổi**
- **Giữ sẵn nhiều RAM trống hơn**: `watermark_scale_factor` 150 / 120 / 200 (Cân bằng / Đa nhiệm / Gaming; gốc 48, bản cũ 64 / 48 / 96), không bao giờ thấp hơn mức gốc. "RAM khả dụng" hiển thị vì vậy thấp hơn khoảng 0,3–0,4 GB; đó là phần giữ sẵn, không phải mất RAM.
- **Đa nhiệm**: swappiness của nhóm app 130, giữ tới 160 app nền.
- **WebUI đếm số lần giao diện phải chờ cấp RAM** (≥16 ms, ≥33 ms) từ lúc bật chế độ, để tự so các chế độ; báo khi có thứ khác đổi lại thông số; các câu mô tả bỏ những lời hứa chưa đo.

## v2.6.3 (2026-12-23) — Lighter WebUI & Per-Feature Switches
*(v2.6.2 chỉ là bản thử, không phát hành.)*
- **Sửa thông báo sai khi bật/tắt tính năng**: trước đây mỗi công tắc chạy lại toàn bộ chế độ và báo "Đã áp dụng chế độ balanced". Nay chỉ áp dụng đúng tính năng vừa đổi, báo đúng tên; báo rõ khi hệ thống không nhận hoặc khi đang ở chế độ Mặc định gốc.
- **WebUI nhẹ hơn**:
  - Đọc thông số nhanh hơn khoảng 3 lần (đo bằng mksh trong chroot, Snapdragon 8s Gen 3: 517 → 173 ms, 409 → 111 tiến trình mỗi lần).
  - Tự làm mới mỗi 10 giây (trước là 5), hoãn khi đang chạm/cuộn, không chạy chồng lệnh; chỉ cập nhật phần tử có giá trị thay đổi.
  - Bỏ `backdrop-filter: blur` và `background-attachment: fixed`, là hai hiệu ứng phải vẽ lại khi cuộn.
  - Trên trình quản lý chạy `ksu.exec` đồng bộ (KernelSU, APatch), WebUI tự nhận ra và chuyển sang `ksu.spawn` để không đứng hình (mới thử bằng mô phỏng, chưa thử trên máy thật).
- **Tự gửi lại lệnh bị mất**: SukiSU Nova bỏ qua lệnh gửi quá sớm khi trang vừa mở mà không báo lại, nên thông số có thể trống tới 5 giây. Nay WebUI gửi lại sau khoảng 1 giây, mọi lệnh có thời hạn chờ, và lỗi hiện ở đầu trang.
- Công tắc phản hồi ngay, không khóa cả trang; tự trả về vị trí cũ nếu lệnh lỗi. Lệnh không có phản hồi không còn bị báo là "OK".

## v2.6.1 (2026-12-22) — Low-Churn RAM Tuning & Non-Destructive Boost
- **Giảm swap liên tục (đo thực tế trên máy 12 GB: ~325 GB swap-out / 38 giờ ở v2.6.0)**:
  - `Đa nhiệm`: `swappiness 90/105/115 → 70/85/100` *(≥10 / 8 / <8 GB)*, `max_cached_processes 256/160 → 160/128`. ZRAM bớt nén/giải nén liên tục → bớt việc cho CPU (có thể giúp giảm hao pin, chưa đo), vẫn giữ nhiều app nền (CacheOomRanker giữ đúng app hay dùng).
  - `Gaming`: `swappiness 30 → 60` *(≥10 GB)* / `50` — không còn ưu tiên xả page cache texture/asset của game trước (giảm load lại map, giảm refault).
- **`dm-*` read_ahead `256 → 128 KB`** cho `Cân bằng` & `Đa nhiệm` (mở app chủ yếu đọc ngẫu nhiên; tránh nạp thừa page cache khi RAM căng). `Gaming` giữ 256 KB cho tải asset tuần tự.
- **Boost RAM không còn phản tác dụng**: bỏ `drop_caches=3` (xóa page cache vốn đã tính trong MemAvailable → app mở lại phải đọc lại UFS) và `compact_memory=1` (dồn bộ nhớ đồng bộ gây khựng, trái triết lý Zero-Stall); bỏ lệnh `recompress type=idle` vô tác dụng (không có trang nào được đánh dấu idle). Nay chỉ `recompress type=huge` (khi kernel có thuật toán phụ) + `zram compact`.
- **Smart Trim**: `pm trim-caches` chỉ chạy khi `/data` trống < 10% và chỉ dọn đủ tới 15% trống — thay vì `trim-caches 999999999999` xóa sạch cache nội bộ của mọi app (app phải tạo lại, tốn ghi UFS).
- Cập nhật mô tả chế độ & nút Boost trong WebUI, GitHub Pages và 4 README (VI / EN / 中文 / RU).

## v2.6.0 (2026-12-22) — Zero-Stall App Launch, Smart RAM-Tier Scaling & Live GitHub Author Card
- **Tối ưu sâu bộ nhớ RAM & I/O chống khựng mở ứng dụng (giữ nguyên triết lý Thuần RAM & Bộ nhớ — Zero Daemon)**:
  - **Tắt hoàn toàn nén phân mảnh chủ động (`vm.compaction_proactiveness=0`)** trên cả 3 chế độ (`Cân bằng`, `Đa nhiệm`, `Gaming`): loại bỏ tình trạng `kcompactd` tự chạy ngầm giữ khóa bộ nhớ gây khựng đúng khoảnh khắc mở app hoặc vuốt đa nhiệm.
  - **Tự động thích ứng theo dung lượng RAM thực tế (`6 GB / 8 GB / ≥10 GB`)**:
    - **`Cân bằng`**: `swappiness=55` *(≥10 GB)* / `65` *(8 GB)* / `75` *(<8 GB)*, `vfs_cache_pressure=50`, `dirty_ratio=15 / dirty_background_ratio=3` → giữ app nóng trực tiếp trên RAM vật lý, hạn chế xả cache APK/DEX và chống dồn ghi bẩn đột ngột.
    - **`Đa nhiệm tối đa`**: `swappiness=90` *(≥10 GB)* / `105` *(8 GB)* / `115` *(<8 GB)*, `vfs_cache_pressure=45`, giữ tối đa tới **`256`** ứng dụng nền (`160` trên 8 GB / `96` trên 6 GB).
    - **`Gaming Ổn định FPS`**: `swappiness=30`, `vfs_cache_pressure=60`, `MGLRU min_ttl_ms=1000 ms`, `UFS none` & `dm-* 256 KB` → bảo vệ tài nguyên game trên RAM vật lý và tải map nhanh không khựng.
  - **Mở rộng `max_cached_processes` hợp chuẩn Android 14–16** (`128` cho Cân bằng, `256` cho Đa nhiệm, `48` cho Gaming trên máy ≥10 GB RAM — thay vì bị ép trần thấp 48/64/32 ở bản cũ gây giết app sớm).
  - **Bổ sung công tắc `CacheOomRanker` (`use_oom_re_ranking=true`, bật mặc định)**: xếp hạng thông minh tiến trình nền theo tần suất mở và mức RAM chiếm dụng giúp tăng mạnh tỷ lệ **Hot Start**; tự khôi phục sạch khi chuyển về `Mặc định gốc` hoặc gỡ module.
  - **Nâng `dm-* read_ahead_kb` lên `256 KB` & tắt `add_random=0`** trên toàn bộ phân vùng `/data` & system `dm-*` giúp tăng tốc đọc tuần tự `.apk`/`.odex`/`.so` khi Cold Start.
- **Nâng cấp WebUI iOS 18/26 Liquid Glass & Trang giới thiệu (đủ 4 ngôn ngữ `VI / EN / 中文 / RU`)**:
  - **Bổ sung thẻ "Tác giả & Mã nguồn" (Author & Source)** ngay trong WebUI và GitHub Pages với **avatar GitHub `@huyzxr` tự động đồng bộ thời gian thực** (hỗ trợ chống cache, tự fallback khi offline) kèm liên kết trực tiếp tới hồ sơ GitHub, kho mã nguồn mở và trang Releases / MIT License (tự mở trình duyệt mượt trong KernelSU WebView).
  - **Mở rộng Kernel Inspector**: hiển thị trực tiếp **`CacheOomRanker / Cached`** và **`dirty_ratio / dirty_bg`**.

## v2.5.0 (2026-12-20) — Pure RAM & Storage Edition (Removed System Smoothness Suite)
- **Gỡ bỏ hoàn toàn toàn bộ mục "Tăng độ mượt hệ thống" khỏi cả lõi engine (`ramopt.sh`) lẫn WebUI (`webroot/index.html`) và trang GitHub Pages**:
  - Xóa hoàn toàn các tinh chỉnh không thuộc phạm vi RAM/Bộ nhớ: **CPU WALT Touch Boost & uclamp**, **`sched_schedstats`**, **GPU Adreno KGSL (`idle_timer` / `bus_split`)**, **Giảm độ trễ mạng TCP (`fq_codel`, TFO, slow_start)**, **Tốc độ hoạt ảnh giao diện (Animation Scale)** và **Bộ công cụ Biên dịch / Quản lý ART (`speed-profile`, `speed`, danh sách app ART)**.
  - Gỡ bỏ dải `Độ mượt hệ thống`, nhãn `WALT/GPU` và các dòng WALT/GPU/TCP trong **Kernel Inspector** — rút gọn dung lượng gói `.zip` từ ~67 KB xuống ~47 KB, nhẹ và sạch hơn hẳn.
  - Khi nâng cấp từ bản `< 2.5.0`, `customize.sh` tự động dọn khóa cấu hình cũ (`CPU_OPT`, `GPU_OPT`, `NET_OPT`, `ANIM_SCALE`), khôi phục lại tỷ lệ hoạt ảnh gốc nếu trước đó đã thay đổi, đồng thời giữ nguyên Profile, ngôn ngữ và cấu hình RAM/ZRAM/UFS của người dùng.
- **Giữ trọn 100% tính năng cốt lõi thuần RAM & Bộ nhớ + Giám sát Nhiệt độ**:
  - **RAM & ZRAM**: MGLRU (`0x0007`), tắt Swap VMA Readahead, 4 chế độ (`Cân bằng`, `Đa nhiệm tối đa`, `Gaming Ổn định FPS` thuần RAM/I/O, `Mặc định gốc`), giải phóng & nén RAM/ZRAM tức thì, cấu hình ZRAM tùy chỉnh an toàn (`lz4m` priority) và giám sát trực tiếp RAM mở rộng (`UFS WB / ZHP / zram_mcomp`).
  - **Bộ nhớ UFS 4.0 & F2FS**: Tinh chỉnh `scheduler`, `read_ahead_kb`, tắt `iostats`, giữ WriteBooster, `FSTRIM` + F2FS GC 6 giây an toàn, dọn cache/crash log an toàn và nút `Dọn rác ART` (`pm art cleanup`) gỡ tệp ODEX thừa.
  - **Giám sát Nhiệt độ & Xung nhịp (chỉ đọc cảm biến)**: Giữ lại khung hiển thị Pin / CPU / Vỏ máy, GPU Max và CPU X4 để theo dõi thermal throttling trực tiếp trong giao diện **iOS 18/26 Liquid Glass (Auto / Light / Dark, 4 ngôn ngữ VI / EN / 中文 / RU)**.

## v2.4.1 (2026-12-13) — Compiled/Total ART Ratio Explanation & Exact KB Display
- **Giải thích trực quan lý do số app đã biên dịch nhỏ hơn tổng số app (đủ 4 ngôn ngữ `VI / EN / 中文 / RU`)**:
  - `cmd_art_list` xuất thêm `TOTAL_USER_APPS` và `TOTAL_UNCOMPILED`, hiển thị ngay tỷ lệ **`đã biên dịch / tổng app`** (ví dụ `95/122 · 4.31 GB`) kèm khung thông tin xanh giải thích rõ các app còn lại ở trạng thái `verify` vì chưa mở dùng để tạo hồ sơ `.prof` cho `speed-profile` hoặc không có mã DEX — hoàn toàn bình thường.
- **Hiển thị chính xác đơn vị `KB` cho các app nhẹ dưới 1 MB** (thay vì làm tròn thành `0 MB`).
- Đồng bộ cập nhật trên WebUI Demo tương tác, trang GitHub Pages và 4 bản README.

## v2.4.0 (2026-12-13) — Per-App Compiled ART Manager & Individual Cleaner
- **Thêm mục "Ứng dụng đã biên dịch ART" ngay trong WebUI iOS (đủ 4 ngôn ngữ `VI / EN / 中文 / RU`)**:
  - Quét nhanh toàn bộ ứng dụng người dùng đã biên dịch AOT (`speed`, `speed-profile`, `everything`, `space-profile`…) qua `dumpsys package dexopt` + đo chính xác dung lượng thư mục `oat/` từng app, sắp xếp từ nặng nhất đến nhẹ nhất.
  - Hỗ trợ **ô tìm kiếm nhanh theo tên gói (package)**, **bộ lọc theo chế độ** (`Tất cả` / `speed` / `speed-profile` kèm số lượng) và nút **Quét lại**.
  - **Nút "Xóa" biên dịch ART riêng cho từng ứng dụng** (`pm delete-dexopt <pkg>` / dự phòng `--reset`) — giải phóng đúng phần dung lượng `.odex`/`.art` của app đó, báo ngay số MB/GB vừa giải phóng, **100% an toàn dữ liệu & không chạm app hệ thống**.
  - **Giữ nguyên nút "Xóa hết biên dịch ART (Tất cả ứng dụng)"** phía trên và tự đồng bộ lại danh sách khi quá trình biên dịch/xóa hàng loạt hoàn tất.
- Nâng cấp bản mô phỏng WebUI Demo tương tác trên GitHub Pages cho phép thử quét, lọc và xóa biên dịch từng ứng dụng trực tiếp trên trình duyệt.

## v2.3.3 (2026-12-13) — ART Compiler Guide (`speed-profile` vs `speed`)
- **Bổ sung hộp giải thích & so sánh trực quan `speed-profile` vs `speed` ngay trong mục Biên dịch ART của WebUI (đủ 4 ngôn ngữ `VI / EN / 中文 / RU`)**:
  - Giải thích rõ bản chất nguồn gốc Google AOSP, thời gian chạy, mức chiếm dụng bộ nhớ (`~0,3–1 GB` vs `10–20 GB`) và **ai nên dùng chế độ nào** (kèm cảnh báo chỉ nên dùng `speed` khi bộ nhớ trống > 40 GB).
  - Nêu rõ việc biên dịch thủ công là **không bắt buộc** (Android tự chạy `speed-profile` khi sạc đêm) và có thể hoàn nguyên hoàn toàn bất cứ lúc nào bằng nút **Xóa biên dịch ART**.
- Cập nhật mô tả chi tiết trên nút bấm, đồng bộ WebUI Demo tương tác, trang GitHub Pages và toàn bộ 4 bản README (`VI / EN / 中文 / RU`).

## v2.3.2 (2026-12-13) — Extended RAM (UFS Writeback / ZHP) Monitor & Compatibility Guard
- **Giám sát trực tiếp RAM mở rộng (OriginOS / Memory Fusion) ngay trên thẻ ZRAM của WebUI**:
  - Tự động đọc `/sys/block/zram0/backing_dev`, `bd_stat` / `zram_wb/stat`, `zhp/enable` và `zram_mcomp/enable` để hiển thị 3 chip trạng thái: **`UFS WB`** (Bật kèm dung lượng đã ghi xuống UFS thực tế hoặc `Tắt (Thuần RAM)`), **`ZHP`** và **`Nén nền` (`zram_mcomp`)** — tự ẩn trên các máy không có node tương ứng.
  - Bổ sung 2 dòng **`ZRAM backing_dev / WB`** và **`ZRAM ZHP / MComp`** trong **Kernel Inspector**.
- **Thêm hộp lưu ý & khuyến nghị tương thích RAM mở rộng ngay trong mục ZRAM (4 ngôn ngữ `VI / EN / 中文 / RU`) + README**:
  - Cảnh báo rõ: nếu đang bật *RAM mở rộng* trong Cài đặt máy thì nên giữ **`Ghi đè ZRAM = TẮT`** (vì `reset` ZRAM sẽ ngắt file đệm UFS `backing_dev`).
  - Gợi ý tối ưu rõ ràng cho máy **≥ 12 GB RAM**: tắt *Nén bộ nhớ ứng dụng* (`zram_mcomp`), chọn tắt *RAM mở rộng* (rồi khởi động lại) để thuần RAM & Gaming đều FPS hoặc giữ bật nếu đa nhiệm 15–20 app / Linux chroot.
- **Tinh chỉnh `cmd_apply_zram()` trong `ramopt.sh`**:
  - Đảo ưu tiên tái nén sang **`lz4m` trước `zstd`** khi dùng `lz4` (khớp OriginOS 6, nhẹ CPU hơn `zstd`).
  - Ghi rõ vào log & thông báo kết quả (4 ngôn ngữ) nếu vừa ngắt `backing_dev` của RAM mở rộng để chuyển sang ZRAM thuần RAM.

## v2.3.1 (2026-12-11) — 1-Tap Clear ART Compilation
- **Thêm nút 1 chạm "Xóa biên dịch ART (Giải phóng bộ nhớ)" ngay trong WebUI iOS (`@huyzxr`)**:
  - Sử dụng lệnh chính chủ Android 14–16 **`pm delete-dexopt`** (tự dự phòng `cmd package compile --reset` trên máy cũ hơn) cho toàn bộ ứng dụng người dùng (`pm list packages -3`), sau đó chạy **`pm art cleanup`** dọn sạch tệp `.odex`/`.vdex` mồ côi.
  - Chạy nền mượt mà kèm **thanh tiến độ trực tiếp**, nút **Dừng** bất cứ lúc nào và **báo cáo dung lượng bộ nhớ vừa giải phóng** (`+MB / +GB`) bằng đủ 4 ngôn ngữ (`VI / EN / 中文 / RU`).
  - **An toàn dữ liệu 100%**: Không xóa dữ liệu, tài khoản đăng nhập hay cài đặt app; giữ nguyên tệp biên dịch của app hệ thống để giao diện luôn mượt.
- Cập nhật bản mô phỏng WebUI Demo tương tác trên GitHub Pages hỗ trợ thử nghiệm trực tiếp tính năng Xóa biên dịch ART.

## v2.3.0 (2026-12-11) — iOS 18/26 Liquid Glass WebUI Edition
- **Thiết kế lại toàn bộ WebUI theo phong cách iOS 18 / 26 Liquid Glass (`@huyzxr`)**:
  - **Hỗ trợ cả Sáng & Tối tự động (`Auto / Light / Dark`)**: Tự đồng bộ theo chế độ hệ thống (`prefers-color-scheme`) kèm nút chuyển nhanh trên thanh kính mờ nổi.
  - **3 Vòng tròn giám sát kiểu Apple Widget**: Hiển thị tức thì phần trăm & dung lượng **RAM vật lý**, **ZRAM nén** và **Bộ nhớ lưu trữ (`/data · F2FS`)** với hiệu ứng chuyển động mượt và tự đổi màu cảnh báo khi tải cao.
  - **Ngôn ngữ thiết kế iOS nguyên bản**: Thanh điều hướng Liquid Glass nổi, tiêu đề lớn kiểu SF Pro Display, icon squircle sắc nét dạng SF Symbols, danh sách nhóm **Inset Grouped** có đường kẻ mảnh, **công tắc xanh lò xo iOS (`51×31px`)**, **Segmented Control** và **Control Center 2×2 tiles** cho 4 chế độ.
  - **Trang GitHub Pages & WebUI Demo tương tác hoàn toàn mới**: Khung iPhone Dynamic Island nhúng trực tiếp WebUI tương tác, đồng bộ tức thì cả ngôn ngữ (`VI / EN / 中文 / RU`) lẫn chế độ màu (`Tự động / Sáng / Tối`).
- **Giữ nguyên 100% lõi tối ưu ổn định & tinh gọn của v2.2.0**: Mặc định chỉ bật các tính năng thuần lợi ích, chế độ Gaming Perf-per-Watt, giám sát nhiệt độ / cảnh báo bóp xung GPU và 0% xung đột với `Snapdragon-Perf-Engine`.

## v2.2.0 (2026-12-10) — Best-Only Defaults & Thermal-Aware Gaming
- **Tinh gọn mặc định (Chỉ bật sẵn những tính năng tốt nhất — 0 đánh đổi pin/nhiệt)**:
  - **Bật mặc định:** MGLRU (`0x0007`), tắt Swap VMA Readahead (`vma_ra_enabled=false`), tắt `sched_schedstats=0`, tối ưu UFS 4.0 & F2FS (`read_ahead_kb`, `iostats=0`, giữ `WriteBooster=1`) và giảm trễ TCP (`fq_codel`, `slow_start=0`, `TFO=3`, `notsent_lowat`).
  - **Tắt mặc định (Tùy chọn):** `CPU WALT Touch Boost` (`CPU_OPT=0`), `GPU Adreno KGSL` (`GPU_OPT=0`), `Animation Scale` (`stock`), `Phantom Procs` (`0`), `ZRAM Override` (`0`).
- **Làm lại chế độ Gaming theo hướng Perf-per-Watt (Ổn định FPS dài hạn)**:
  - Giữ tối ưu RAM vật lý (`swappiness=40`, đệm ~110 MB, `compaction=0`), `UFS none` & `TCP low-latency` giúp giảm khựng mà không sinh thêm nhiệt.
  - Kể cả khi người dùng tự bật `CPU_OPT`/`GPU_OPT` trong Gaming, không còn boost nhân X4 hay khóa `bus_split=0` gây quá nhiệt DDR/CPU và tránh chạm ngưỡng bóp GPU xuống `255 MHz`.
- **Giám sát Nhiệt độ & Cảnh báo Thermal Throttling trực tiếp trong WebUI**:
  - Hiển thị nhiệt độ Pin / CPU / Vỏ máy, xung trần `GPU Max` (so với `1100 MHz`) và `CPU X4 Max` kèm cảnh báo màu (Mát / Hơi ấm / Đang bóp xung do nóng) bằng cả 4 ngôn ngữ `VI / EN / 中文 / RU`.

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
