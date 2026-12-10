#!/system/bin/sh
# service.sh — Tự động áp dụng tối ưu sau khi khởi động (@huyzxr)
# Không chạy daemon nền vĩnh viễn -> 0% hao pin, 0 KB tốn RAM nền.

MODDIR="${0%/*}"
ENGINE="$MODDIR/bin/ramopt.sh"

# Chờ hệ thống khởi động hoàn tất (tối đa 120 giây)
i=0
while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ] && [ "$i" -lt 60 ]; do
  sleep 2
  i=$((i + 1))
done

# Chờ thêm để OriginOS / vendor post_boot hoàn tất thiết lập ZRAM & I/O gốc
sleep 15

[ -x "$ENGINE" ] || chmod 0755 "$ENGINE" 2>/dev/null

# 1. Chụp thông số gốc hệ thống (chỉ chạy đúng 1 lần duy nhất nếu chưa có)
"$ENGINE" snapshot >/dev/null 2>&1

# 2. Áp dụng cấu hình tối ưu hiện tại
"$ENGINE" apply >/dev/null 2>&1

# 3. Áp dụng cấu hình ZRAM tùy chỉnh (nếu người dùng bật ZRAM_CUSTOM=1)
"$ENGINE" apply_zram_boot >/dev/null 2>&1

# 4. Kiểm tra đồng bộ lại một lần nữa sau 20 giây đề phòng service hãng ghi đè muộn
sleep 20
"$ENGINE" apply --silent >/dev/null 2>&1
