#!/system/bin/sh
# customize.sh — RAM & Storage Optimizer v2.3.1 (@huyzxr) · VI / EN / 中文 / RU

_loc="$(getprop persist.sys.locale 2>/dev/null)"
[ -z "$_loc" ] && _loc="$(getprop persist.sys.language 2>/dev/null)"
[ -z "$_loc" ] && _loc="$(getprop ro.product.locale 2>/dev/null)"
case "$_loc" in
  vi*|VI*) UI_LANG="vi" ;;
  zh*|ZH*) UI_LANG="zh" ;;
  ru*|RU*) UI_LANG="ru" ;;
  *) UI_LANG="en" ;;
esac

t() {
  case "$UI_LANG" in
    vi) printf '%s' "$1" ;;
    zh) printf '%s' "$3" ;;
    ru) printf '%s' "$4" ;;
    *)  printf '%s' "$2" ;;
  esac
}

ui_print "================================================"
ui_print "  RAM & Storage Optimizer v2.3.1 (VI/EN/中文/RU)"
ui_print "  iOS Liquid Glass UI · Thermal-Aware · @huyzxr "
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

ui_print "- $(t 'Thiết bị' 'Device' '设备' 'Устройство'): ${BRAND:-Android} ${MODEL:-unknown} (Android ${ANDROID_VER:-?})"
[ -n "$SOC_MACHINE" ] && ui_print "- SoC: $SOC_MACHINE"
ui_print "- Kernel: ${KERNEL_VER:-unknown} · RAM: ${MEM_TOTAL_MB} MB"

if [ -f /sys/kernel/mm/lru_gen/enabled ]; then
  ui_print "- MGLRU: $(t 'Hỗ trợ (Bật mặc định)' 'Supported (ON by default)' '已支持（默认开启）' 'Поддерживается (ВКЛ по умолчанию)')"
else
  ui_print "- MGLRU: $(t 'Không có (tự bỏ qua)' 'Unavailable (auto-skipped)' '不支持（自动跳过）' 'Не поддерживается (пропущено)')"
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
  ui_print "- ZRAM: ${ZSIZE_MB} MB (${ZALGO})"
fi

set_perm_recursive "$MODPATH/bin" 0 0 0755 0755
set_perm_recursive "$MODPATH/webroot" 0 0 0755 0644
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

DATA_DIR="/data/adb/ram_storage_opt"
CFG="$DATA_DIR/config.conf"
mkdir -p "$DATA_DIR" 2>/dev/null

# Chỉ bật mặc định các tính năng thuần lợi ích (không tốn pin / không gây nóng):
# MGLRU=1, VMA_RA_OFF=1, NET_OPT=1, sched_schedstats=0, UFS/F2FS tuning.
# Tắt mặc định các tùy chọn có thể ảnh hưởng pin/nhiệt/thói quen: CPU_OPT=0, GPU_OPT=0, ANIM_SCALE=stock.
if [ ! -f "$CFG" ]; then
  cat <<'EOF' > "$CFG"
PROFILE=balanced
LANG_UI=auto
MGLRU=1
VMA_RA_OFF=1
PHANTOM_FIX=0
IO_SCHED=auto
CPU_OPT=0
GPU_OPT=0
NET_OPT=1
ANIM_SCALE=stock
ZRAM_CUSTOM=0
ZRAM_SIZE_GB=12
ZRAM_ALGO=lz4
OPT_DEFAULTS_V22=1
EOF
  ui_print "- $(t 'Đã tạo cấu hình tối ưu nhất v2.2.0 (chỉ bật tính năng thuần lợi ích)' 'Created v2.2.0 best-only default config' '已创建 v2.2.0 精简默认配置（仅开启无副作用核心优化）' 'Создана оптимальная конфигурация v2.2.0 (только лучшие опции по умолчанию)')"
else
  # Di chuyển 1 lần từ bản < 2.2.0 sang mặc định sạch/mát hơn (giữ nguyên Profile, Ngôn ngữ, ZRAM...)
  if ! grep -q '^OPT_DEFAULTS_V22=1$' "$CFG" 2>/dev/null; then
    grep -v -E '^(CPU_OPT|GPU_OPT|ANIM_SCALE|OPT_DEFAULTS_V22)=' "$CFG" > "${CFG}.tmp" 2>/dev/null || true
    mv "${CFG}.tmp" "$CFG" 2>/dev/null || true
    cat <<'EOF' >> "$CFG"
CPU_OPT=0
GPU_OPT=0
ANIM_SCALE=stock
OPT_DEFAULTS_V22=1
EOF
    ui_print "- $(t 'Đã cập nhật lên mặc định tối ưu mới v2.2.0 (tắt sẵn CPU/GPU Boost tránh nóng)' 'Migrated to cooler v2.2.0 defaults (CPU/GPU Boost now optional OFF)' '已迁移至更凉爽的 v2.2.0 默认配置（CPU/GPU 加速改为默认关闭）' 'Применены оптимальные настройки v2.2.0 (буст CPU/GPU теперь опционально ВЫКЛ)')"
  else
    ui_print "- $(t 'Giữ nguyên cấu hình người dùng hiện tại' 'Preserved your existing v2.2.0+ configuration' '已保留当前自定义配置' 'Текущие настройки сохранены')"
  fi
  grep -q '^LANG_UI=' "$CFG" 2>/dev/null || echo "LANG_UI=auto" >> "$CFG"
  grep -q '^NET_OPT=' "$CFG" 2>/dev/null || echo "NET_OPT=1" >> "$CFG"
fi

ui_print ""
ui_print "=== $(t 'MỚI TRONG v2.3.1' 'NEW IN v2.3.1' 'v2.3.1 更新亮点' 'НОВОЕ В v2.3.1') ==="
ui_print "+ $(t 'Thêm nút 1 chạm Xóa biên dịch ART (pm delete-dexopt + cleanup) ngay trong WebUI kèm thanh tiến độ & báo dung lượng giải phóng' 'Added 1-tap Clear ART Compilation (pm delete-dexopt + cleanup) in WebUI with live progress & freed storage report' 'WebUI 新增一键清除 ART 编译（pm delete-dexopt + cleanup），带实时进度条与释放空间统计' 'Добавлена кнопка 1-клик удаления компиляции ART (pm delete-dexopt + cleanup) с прогресс-баром и отчётом об освобождённом месте')"
ui_print "+ $(t 'Giao diện WebUI phong cách iOS 18/26 Liquid Glass (Sáng / Tối / Tự động), 3 vòng tròn giám sát RAM/ZRAM/F2FS' 'iOS 18/26 Liquid Glass WebUI (Auto / Light / Dark) with 3 circular telemetry rings (RAM/ZRAM/F2FS)' 'iOS 18/26 液态玻璃风格 WebUI（自动 / 浅色 / 深色）与 RAM/ZRAM/F2FS 三环监控' 'WebUI в стиле iOS 18/26 Liquid Glass (Авто / Светлая / Тёмная) и 3 круговых виджета RAM/ZRAM/F2FS')"
ui_print "+ $(t 'Giữ nguyên mặc định tinh gọn, chế độ Gaming Perf-per-Watt & 0% xung đột' 'Keeps best-only defaults, Perf-per-Watt Gaming mode & zero-daemon efficiency' '延续零副作用默认配置、能效优先游戏模式与零常驻后台设计' 'Сохранены оптимальные умолчания, игровой режим Perf-per-Watt и Zero Daemon')"
ui_print "================================================"
