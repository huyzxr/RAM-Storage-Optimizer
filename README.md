<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.7.0 iOS Liquid Glass Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=007aff&label=Phiên%20bản)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=34c759&label=Lượt%20tải)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![UI](https://img.shields.io/badge/WebUI-iOS%20Liquid%20Glass-5856d6?style=for-the-badge)](https://huyzxr.github.io/RAM-Storage-Optimizer/)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-af52de?style=for-the-badge&logo=linux&logoColor=white)](#tính-năng-nổi-bật)
  [![License](https://img.shields.io/badge/License-MIT-636366?style=for-the-badge)](LICENSE)

  <br/>

  **🇻🇳 Tiếng Việt** · **[🇺🇸 English](README_EN.md)** · **[🇨🇳 简体中文](README_ZH.md)** · **[🇷🇺 Русский](README_RU.md)**

  <br/>

  **[🌐 Trang Giới Thiệu & Demo WebUI iOS v2.7.0](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Tải Module (.zip) v2.7.0](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.7.0/RAM_Storage_Optimizer_v2.7.0_huyzxr.zip)** ·
  **[📜 Changelog](CHANGELOG.md)**

</div>

---

## Giới thiệu

**RAM & Storage Optimizer v2.7.0** là module root đa ngôn ngữ (**Tiếng Việt · English · 简体中文 · Русский**) dành cho **KernelSU / KernelSU Next / APatch / Magisk**, trang bị **WebUI phong cách iOS 18 / 26 Liquid Glass (hỗ trợ cả Sáng & Tối tự động)**. Module chỉ tập trung vào **RAM (giữ sẵn RAM trống cho giao diện, swappiness đúng nhóm app, ZRAM, giám sát RAM mở rộng UFS WB/ZHP)** và **bộ nhớ lưu trữ (gom F2FS, TRIM, dọn rác an toàn)** ở cấp độ nhân Linux (`GKI 6.1+`).

- **Chỉ đổi những gì có lý do**: MGLRU, THP, bộ lập lịch I/O và đọc trước giữ nguyên theo máy. Mỗi giá trị được đọc lại sau khi ghi để chắc hệ thống đã nhận.
- **Thuần RAM & Bộ nhớ**: Không chạm vào CPU WALT, GPU KGSL, TCP mạng, Animation Scale hay biên dịch ART.
- **Zero Daemon**: Ghi thông số lúc khởi động rồi thoát sạch, **0 tiến trình chạy nền**.
- **0% xung đột** khi dùng song song với module hiệu năng **[Snapdragon Perf & Game Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)** của `@huyzxr`.

---

## Mới trong v2.7.0 — Sửa Lỗi Lõi & Chỉ Đổi Những Gì Có Lý Do

- **swappiness giờ mới tới được app**: bản cũ ghi `vm.swappiness`, nhưng Android xếp app vào các nhóm `/dev/memcg/apps/*` có mức riêng. Nay chế độ Đa nhiệm đặt thẳng vào nhóm app.
- **Giữ sẵn nhiều RAM trống hơn**: `watermark_scale_factor` là `150 / 120 / 200` (Cân bằng / Đa nhiệm / Gaming), nhằm để giao diện ít phải đứng chờ dọn RAM. Vì vậy "RAM khả dụng" trên máy 12 GB hiển thị thấp hơn khoảng 0,3–0,4 GB; đó là phần giữ sẵn, không phải mất RAM.
- **Trả về mức của hãng**: MGLRU, THP, đọc trước (read-ahead) và hàng đợi I/O. Muốn dùng MGLRU thì bật trong WebUI.
- **Không còn báo "OK" sai**: giá trị nào hệ thống không nhận thì WebUI nêu tên.
- **Khôi phục gốc đúng hơn**: thông số gốc được chụp lại mỗi lần kernel khởi động; gỡ module trả đúng những gì module đã đổi.
- **ZRAM riêng, gom F2FS và dọn cache an toàn hơn**: không dựng được ZRAM mới thì dựng lại như cũ; gom F2FS tối đa 45 giây và dừng sớm khi xong; chỉ xóa cache cũ hơn 1 ngày.
- **Đếm số lần giao diện phải chờ RAM** (≥16 ms, ≥33 ms) ngay dưới phần chọn chế độ, để bạn tự so các chế độ *(cần kernel có bộ đếm này, như vivo / iQOO)*.
- Bỏ hai công tắc không có tác dụng: `CacheOomRanker` và Swap VMA Readahead.

> Đã thử bằng mô phỏng cho máy 6–24 GB RAM và chạy khô (chỉ in ra, không ghi) trên V2352A. Mức giảm khựng so với v2.6.3 chưa được đo.

## Mới trong v2.6.3 — WebUI Nhẹ Hơn & Công Tắc Áp Dụng Riêng Từng Tính Năng

- **Công tắc làm đúng việc, báo đúng tên**: bật/tắt một tính năng chỉ áp dụng tính năng đó, thay vì chạy lại cả chế độ.
- **WebUI nhẹ hơn**: đọc thông số nhanh hơn khoảng 3 lần (`517 → 173 ms`, `409 → 111` tiến trình mỗi lần, đo trên Snapdragon 8s Gen 3), tự làm mới mỗi 10 giây, hoãn khi đang cuộn, bỏ hiệu ứng làm mờ phải vẽ lại khi cuộn.
- **Tự gửi lại lệnh & báo lỗi ở đầu trang**: SukiSU Nova bỏ qua lệnh gửi quá sớm khi trang vừa mở; WebUI gửi lại sau khoảng 1 giây.
- **KernelSU / APatch**: tự chuyển sang `ksu.spawn` khi nhận thấy `ksu.exec` làm đứng giao diện *(mới thử bằng mô phỏng, chưa thử trên máy thật)*.

Các bản trước: xem [CHANGELOG](CHANGELOG.md).

---

## Tính năng nổi bật

### 1. Tối ưu RAM & ZRAM thực thụ ở cấp Kernel
- **Giữ sẵn RAM trống (`watermark_scale_factor`, `min_free_kbytes`)**: kernel dọn RAM sớm hơn ở nền, để app và giao diện ít phải tự dọn (Direct Reclaim). Không bao giờ đặt thấp hơn mức gốc của máy.
- **swappiness theo nhóm app**: đặt vào `/dev/memcg/apps/*`; Launcher, SystemUI, `system_server` và camera luôn giữ mức gốc.
- **MGLRU theo máy**: không tự bật, chọn được trong WebUI.
- **Thu gọn ZRAM 1 chạm**: `zram0/recompress type=huge` → `zram0/compact=1`, không xóa cache trang và không ép dồn bộ nhớ.
- **Tùy chỉnh ZRAM an toàn (Tùy chọn)**: Mặc định giữ ZRAM gốc & ZHP/Memory Fusion của hãng; nếu bật tùy chỉnh (`4–16 GB`, `lz4` / `zstd` / `lzo-rle`), module kiểm tra RAM trống trước khi thao tác, kiểm tra lại sau khi dựng và dựng lại như cũ nếu không thành công.
  > **Lưu ý cho máy RAM ≥ 12 GB (OriginOS / Memory Fusion):** Nên giữ **TẮT** *Nén bộ nhớ ứng dụng* (`zram_mcomp`). Nếu ưu tiên **Gaming đều FPS & thuần RAM**, có thể **TẮT** *RAM mở rộng* trong Cài đặt máy (rồi khởi động lại); nếu giữ **BẬT** *RAM mở rộng* để đa nhiệm 15–20 app / Linux chroot, hãy giữ **`Ghi đè ZRAM = TẮT`** trong module để không ngắt file đệm UFS `backing_dev`.

### 2. Bộ nhớ lưu trữ UFS & F2FS + Dọn rác an toàn
- **Gom phân mảnh F2FS** tối đa 45 giây, dừng sớm khi không gom thêm được, luôn tự trả `gc_urgent=0`, rồi yêu cầu hệ thống **TRIM** (chạy ngầm).
- **UFS WriteBooster, đọc trước và hàng đợi I/O** giữ nguyên theo máy; bộ lập lịch I/O chọn được trong WebUI.
- **Dọn cache & log lỗi cũ hơn 1 ngày**: `Android/data/*/cache/`, `tombstones`, `anr`, `dropbox`; `pm trim-caches` chỉ chạy khi `/data` còn trống dưới 10%; `pm art cleanup` xóa tệp ODEX thừa. Không xóa ảnh, video, đăng nhập, `code_cache` hay `Android/obb`.

### 3. Giám sát trực tiếp & Khôi phục 1 chạm
- **Giám sát Nhiệt độ & Xung nhịp**: Chỉ đọc cảm biến Pin / CPU / Vỏ máy, GPU Max và CPU X4 — hoàn toàn không can thiệp tần số.
- **Đếm số lần giao diện phải chờ RAM** *(kernel vivo / iQOO)*: tính từ lúc bật chế độ đang dùng.
- **Chống kill tiến trình nền (Phantom Procs — Tùy chọn)**: Tắt việc Android đếm và giết tiến trình con, dành cho Termux / Linux chroot.
- **Chụp thông số gốc tự động**: Chụp lại mỗi lần kernel khởi động và hoàn nguyên mọi thông số module đã đổi chỉ bằng 1 chạm.

---

## Bảng so sánh 4 chế độ tối ưu

| Tham số Kernel / Hệ thống | Cân bằng *(Mặc định)* | Đa nhiệm tối đa | Gaming | Mặc định gốc |
| :--- | :---: | :---: | :---: | :---: |
| **`watermark_scale_factor`** ¹ | `150` | `120` | `200` | Theo máy gốc |
| **`min_free_kbytes`** ¹ | `24 MB` | Theo máy gốc | `32 MB` | Theo máy gốc |
| **swappiness của nhóm app** | Theo máy gốc | `130` | Theo máy gốc | Theo máy gốc |
| **`max_cached_processes` *(≥10G / 8G / <8G)*** ¹ | `128 / 96 / 64` | `160 / 128 / 96` | Theo máy gốc | Theo máy gốc |
| **`vfs_cache_pressure`** | `50` | `50` | `50` | Theo máy gốc |
| **`dirty_ratio` / `dirty_bg`** | `15% / 3%` | `15% / 3%` | `20% / 5%` | Theo máy gốc |
| **`dirty_expire` / `writeback`** | `3 s / 5 s` | `3 s / 5 s` | `5 s / 10 s` | Theo máy gốc |
| **MGLRU, bộ lập lịch I/O** | Theo máy *(chọn được)* | Theo máy *(chọn được)* | Theo máy *(chọn được)* | Theo máy gốc |
| **THP, đọc trước, hàng đợi I/O** | Không đụng | Không đụng | Không đụng | Không đụng |

¹ *Chỉ nâng, không bao giờ thấp hơn mức gốc của máy. `watermark_scale_factor` tự giảm trên máy nhiều RAM để phần giữ sẵn không vượt quá khoảng 560 MB.*

---

## Kiến trúc hệ thống

<div align="center">
  <img src="assets/architecture.svg" alt="RAM & Storage Optimizer Architecture" width="100%" />
</div>

---

## Cài đặt & Xác thực (Checksum)

1. Tải **[RAM_Storage_Optimizer_v2.7.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.7.0/RAM_Storage_Optimizer_v2.7.0_huyzxr.zip)**.
2. Flash trực tiếp trong **KernelSU / APatch / Magisk** rồi khởi động lại máy.
3. Mở **WebUI** để điều khiển bằng giao diện iOS Liquid Glass (trên Magisk dùng kèm **WebUI-X**).

```text
SHA-256: 5964c3e3034050a1b4ccf82ee358e816996a0891d28be6cd747a7680472c5975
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
