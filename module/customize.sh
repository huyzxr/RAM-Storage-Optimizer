#!/system/bin/sh
# customize.sh — RAM & Storage Optimizer v2.1.1 (@huyzxr) · VI / EN / 中文 / RU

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
ui_print "  RAM & Storage Optimizer v2.1.1 (VI/EN/中文/RU)"
ui_print "  GKI 6.1+ · WALT · Adreno · UFS/F2FS · @huyzxr "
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
  ui_print "- MGLRU: $(t 'Hỗ trợ' 'Supported' '已支持' 'Поддерживается')"
else
  ui_print "- MGLRU: $(t 'Không có (tự bỏ qua)' 'Unavailable (auto-skipped)' '不支持（自动跳过）' 'Не поддерживается (пропущено)')"
fi
if [ -d /proc/sys/walt ]; then
  ui_print "- CPU WALT & Touch Boost: $(t 'Hỗ trợ' 'Supported' '已支持' 'Поддерживается')"
else
  ui_print "- CPU WALT: $(t 'Không có (chế độ cơ bản)' 'Unavailable (basic mode)' '不支持（基础模式）' 'Не поддерживается (базовый режим)')"
fi
if [ -d /sys/class/kgsl/kgsl-3d0 ]; then
  ui_print "- GPU Adreno KGSL: $(t 'Hỗ trợ' 'Supported' '已支持' 'Поддерживается')"
else
  ui_print "- GPU Adreno: $(t 'Không có (tự bỏ qua)' 'Unavailable (auto-skipped)' '不支持（自动跳过）' 'Не поддерживается (пропущено)')"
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

if [ ! -f "$CFG" ]; then
  cat <<'EOF' > "$CFG"
PROFILE=balanced
LANG_UI=auto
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
  ui_print "- $(t 'Đã tạo cấu hình mặc định v2.1.1 (Cân bằng + Mượt toàn diện)' 'Created default v2.1.1 config (Balanced + Full Smoothness)' '已创建 v2.1.1 默认配置（均衡 + 全面流畅）' 'Создана конфигурация по умолчанию v2.1.1 (Баланс + Плавность)')"
else
  grep -q '^LANG_UI=' "$CFG" 2>/dev/null || echo "LANG_UI=auto" >> "$CFG"
  grep -q '^CPU_OPT=' "$CFG" 2>/dev/null || echo "CPU_OPT=1" >> "$CFG"
  grep -q '^GPU_OPT=' "$CFG" 2>/dev/null || echo "GPU_OPT=1" >> "$CFG"
  grep -q '^NET_OPT=' "$CFG" 2>/dev/null || echo "NET_OPT=1" >> "$CFG"
  grep -q '^ANIM_SCALE=' "$CFG" 2>/dev/null || echo "ANIM_SCALE=0.85" >> "$CFG"
  ui_print "- $(t 'Giữ nguyên cấu hình cũ và nâng cấp lên v2.1.1' 'Preserved existing config and upgraded to v2.1.1' '已保留旧配置并升级至 v2.1.1' 'Существующие настройки сохранены, обновлено до v2.1.1')"
fi

ui_print ""
ui_print "=== $(t 'HƯỚNG DẪN' 'INSTRUCTIONS' '使用说明' 'ИНСТРУКЦИЯ') ==="
ui_print "1. $(t 'Khởi động lại máy để kích hoạt đầy đủ.' 'Reboot your device to activate all tweaks.' '请重启设备以完整启用所有优化。' 'Перезагрузите устройство для активации всех оптимизаций.')"
ui_print "2. $(t 'Mở WebUI (VI / EN / 中文 / RU) trong KernelSU / APatch / WebUI-X.' 'Open WebUI (VI / EN / 中文 / RU) in KernelSU / APatch / WebUI-X.' '在 KernelSU / APatch / WebUI-X 中打开多语言 WebUI。' 'Откройте WebUI (VI / EN / 中文 / RU) в KernelSU / APatch / WebUI-X.')"
ui_print "3. $(t 'Nhấn nút Action trên module để tối ưu nhanh 1 chạm.' 'Tap the module Action button anytime for 1-tap optimization.' '随时点击模块 Action 按钮即可一键快速优化。' 'Нажмите Action у модуля в любой момент для быстрой оптимизации.')"
ui_print "================================================"
