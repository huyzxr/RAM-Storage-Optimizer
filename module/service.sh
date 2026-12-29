#!/system/bin/sh
# service.sh — Áp dụng lại chế độ đã chọn sau mỗi lần khởi động (@huyzxr)
# Chạy xong là thoát, không để lại tiến trình nào chạy ngầm.

MODDIR="${0%/*}"
ENGINE="$MODDIR/bin/ramopt.sh"
[ -x "$ENGINE" ] || chmod 0755 "$ENGINE" 2>/dev/null

# Chờ tới khi điều kiện đúng, tối đa $1 lần, mỗi lần cách nhau 2 giây
wait_for() {
  _n="$1"; shift
  while [ "$_n" -gt 0 ] && ! "$@"; do
    sleep 2
    _n=$((_n - 1))
  done
}
booted()   { [ "$(getprop sys.boot_completed 2>/dev/null)" = "1" ]; }
# Sau khởi động mềm, sys.boot_completed vẫn là 1 từ lần trước dù Android chưa lên lại
android_up() { settings get global device_provisioned >/dev/null 2>&1; }

wait_for 150 booted
# Chờ kịch bản khởi động của hãng đặt xong thông số gốc (RAM, ZRAM, I/O)
sleep 15
wait_for 60 android_up

# Lưu thông số gốc của lần khởi động này rồi áp dụng chế độ đang chọn
"$ENGINE" apply >/dev/null 2>&1

# ZRAM riêng: chỉ chạy khi người dùng đã bật trong WebUI
"$ENGINE" apply_zram_boot >/dev/null 2>&1

# Kiểm tra lại một lần, phòng khi hãng ghi đè muộn. Giá trị nào còn đúng thì không ghi lại.
sleep 20
"$ENGINE" apply --silent >/dev/null 2>&1
