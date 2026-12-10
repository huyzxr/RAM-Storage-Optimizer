#!/system/bin/sh
# customize.sh — RAM & Storage Optimizer v1.0.0 (@huyzxr)

ui_print "================================================"
ui_print "     RAM & Storage Optimizer (GKI 6.1 / UFS)    "
ui_print "     Version: 1.0.0 · Author: @huyzxr           "
ui_print "================================================"

MODEL="$(getprop ro.product.model 2>/dev/null)"
BRAND="$(getprop ro.product.brand 2>/dev/null)"
ANDROID_VER="$(getprop ro.build.version.release 2>/dev/null)"
KERNEL_VER="$(uname -r 2>/dev/null)"
SOC_MACHINE="$(cat /sys/devices/soc0/machine 2>/dev/null || getprop ro.soc.model 2>/dev/null)"

MEM_TOTAL_KB=0
while IFS=': ' read -r k v _; do
  if [ "$k" = "MemTotal" ]; then
    MEM_TOTAL_KB="$v"
    break
  fi
done < /proc/meminfo 2>/dev/null
MEM_TOTAL_MB=$((MEM_TOTAL_KB / 1024))

ui_print "- Thiết bị: ${BRAND:-Android} ${MODEL:-unknown} (Android ${ANDROID_VER:-?})"
[ -n "$SOC_MACHINE" ] && ui_print "- SoC: $SOC_MACHINE"
ui_print "- Kernel: ${KERNEL_VER:-unknown}"
ui_print "- RAM vật lý: ${MEM_TOTAL_MB} MB"

if [ -f /sys/kernel/mm/lru_gen/enabled ]; then
  ui_print "- MGLRU (Multi-Gen LRU): Hỗ trợ (sẵn sàng kích hoạt)"
else
  ui_print "- MGLRU: Không có trên kernel này (tự bỏ qua an toàn)"
fi

if [ -d /sys/block/zram0 ]; then
  ZSIZE="$(cat /sys/block/zram0/disksize 2>/dev/null || echo 0)"
  if [ "${#ZSIZE}" -gt 3 ]; then
    _zk="${ZSIZE%???}"
    _zk=$((_zk - (_zk / 128) * 3))
    ZSIZE_MB=$((_zk / 1024))
  else
    ZSIZE_MB=0
  fi
  ZALGO="$(cat /sys/block/zram0/comp_algorithm 2>/dev/null)"
  ui_print "- ZRAM hiện tại: ${ZSIZE_MB} MB (${ZALGO})"
fi

if [ -d /sys/fs/f2fs ]; then
  F2FS_LIST="$(ls /sys/fs/f2fs 2>/dev/null | tr '\n' ' ')"
  ui_print "- F2FS sysfs: ${F2FS_LIST:-không phát hiện}"
fi

# Cấp quyền thực thi cho toàn bộ script
set_perm_recursive "$MODPATH/bin" 0 0 0755 0755
set_perm_recursive "$MODPATH/webroot" 0 0 0755 0644
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

# Khởi tạo thư mục cấu hình bền vững (giữ lại khi cập nhật module)
DATA_DIR="/data/adb/ram_storage_opt"
mkdir -p "$DATA_DIR" 2>/dev/null
if [ ! -f "$DATA_DIR/config.conf" ]; then
  cat <<'EOF' > "$DATA_DIR/config.conf"
PROFILE=balanced
MGLRU=1
VMA_RA_OFF=1
PHANTOM_FIX=0
IO_SCHED=auto
ZRAM_CUSTOM=0
ZRAM_SIZE_GB=12
ZRAM_ALGO=lz4
EOF
  ui_print "- Đã tạo cấu hình mặc định: Chế độ Cân bằng (Balanced)"
else
  ui_print "- Giữ nguyên cấu hình cũ tại $DATA_DIR/config.conf"
fi

ui_print ""
ui_print "=== HƯỚNG DẪN SỬ DỤNG ==="
ui_print "1. Khởi động lại máy để tự động chụp thông số gốc"
ui_print "   và kích hoạt chế độ tối ưu mặc định (Cân bằng)."
ui_print "2. Mở WebUI trong KernelSU / APatch / WebUI-X để:"
ui_print "   - Giám sát RAM, ZRAM, UFS/F2FS trực tiếp"
ui_print "   - Đổi nhanh: Cân bằng / Đa nhiệm / Gaming / Gốc"
ui_print "   - Dọn RAM, Cache rác, FSTRIM & F2FS GC 1 chạm"
ui_print "3. Nhấn nút Action trên module để tối ưu nhanh bất cứ lúc nào."
ui_print "================================================"
