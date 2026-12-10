#!/system/bin/sh
# customize.sh — RAM & Storage Optimizer v2.0.0 (@huyzxr)

ui_print "================================================"
ui_print "   RAM & Storage Optimizer v2.0.0 (Full Smooth) "
ui_print "   GKI 6.1+ · WALT · Adreno · UFS/F2FS · @huyzxr"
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
ui_print "- Kernel: ${KERNEL_VER:-unknown} · RAM: ${MEM_TOTAL_MB} MB"

[ -f /sys/kernel/mm/lru_gen/enabled ] && ui_print "- MGLRU (Multi-Gen LRU): Hỗ trợ" || ui_print "- MGLRU: Không có (tự bỏ qua)"
[ -d /proc/sys/walt ] && ui_print "- CPU WALT Scheduler & Touch Boost: Hỗ trợ" || ui_print "- CPU WALT: Không có (dùng chế độ cơ bản)"
[ -d /sys/class/kgsl/kgsl-3d0 ] && ui_print "- GPU Adreno KGSL: Hỗ trợ" || ui_print "- GPU Adreno: Không có (tự bỏ qua)"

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

# Cấp quyền thực thi cho toàn bộ script
set_perm_recursive "$MODPATH/bin" 0 0 0755 0755
set_perm_recursive "$MODPATH/webroot" 0 0 0755 0644
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

# Khởi tạo / nâng cấp cấu hình bền vững
DATA_DIR="/data/adb/ram_storage_opt"
CFG="$DATA_DIR/config.conf"
mkdir -p "$DATA_DIR" 2>/dev/null

if [ ! -f "$CFG" ]; then
  cat <<'EOF' > "$CFG"
PROFILE=balanced
MGLRU=1
VMA_RA_OFF=1
PHANTOM_FIX=0
IO_SCHED=auto
CPU_OPT=1
GPU_OPT=1
NET_OPT=1
ANIM_SCALE=0.85
ZRAM_CUSTOM=0
ZRAM_SIZE_GB=12
ZRAM_ALGO=lz4
EOF
  ui_print "- Đã tạo cấu hình mặc định v2.0.0 (Cân bằng + Mượt toàn diện)"
else
  # Nâng cấp mượt từ v1.0.0: giữ nguyên tùy chọn cũ, bổ sung khóa mới v2.0.0
  grep -q '^CPU_OPT=' "$CFG" 2>/dev/null || echo "CPU_OPT=1" >> "$CFG"
  grep -q '^GPU_OPT=' "$CFG" 2>/dev/null || echo "GPU_OPT=1" >> "$CFG"
  grep -q '^NET_OPT=' "$CFG" 2>/dev/null || echo "NET_OPT=1" >> "$CFG"
  grep -q '^ANIM_SCALE=' "$CFG" 2>/dev/null || echo "ANIM_SCALE=0.85" >> "$CFG"
  ui_print "- Đã giữ cấu hình cũ và bổ sung các tính năng mới v2.0.0"
fi

ui_print ""
ui_print "=== MỚI TRONG v2.0.0 ==="
ui_print "+ CPU WALT Touch Boost, down_rate_limit, upmigrate & uclamp"
ui_print "+ Tắt sched_schedstats giảm overhead chuyển ngữ cảnh"
ui_print "+ GPU Adreno (idle_timer & bus_split) chống hụt FPS"
ui_print "+ Biên dịch ứng dụng ART (speed-profile / speed) có tiến độ"
ui_print "+ Chỉnh tốc độ hoạt ảnh mượt (0.5x / 0.75x / 0.85x / 1.0x)"
ui_print "+ Giảm độ trễ mạng TCP (slow_start, TFO, notsent_lowat, qdisc)"
ui_print ""
ui_print "Hãy khởi động lại máy để áp dụng đầy đủ & mở WebUI!"
ui_print "================================================"
