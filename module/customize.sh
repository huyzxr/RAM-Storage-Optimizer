#!/system/bin/sh
# customize.sh — Trình cài đặt RAM & Storage Optimizer (@huyzxr) · VI / EN / 中文 / RU

VER="$(grep '^version=' "$MODPATH/module.prop" 2>/dev/null | head -n 1 | cut -d= -f2)"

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
ui_print "  RAM & Storage Optimizer v$VER"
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

ui_print "- $(t 'Thiết bị' 'Device' '设备' 'Устройство'): ${BRAND:-Android} ${MODEL:-unknown} (Android ${ANDROID_VER:-?})"
[ -n "$SOC_MACHINE" ] && ui_print "- SoC: $SOC_MACHINE"
ui_print "- Kernel: ${KERNEL_VER:-unknown} · RAM: $((MEM_TOTAL_KB / 1024)) MB"

if [ -d /sys/block/zram0 ]; then
  ZSIZE="$(cat /sys/block/zram0/disksize 2>/dev/null || echo 0)"
  ZSIZE_MB=0
  if [ "${#ZSIZE}" -gt 3 ]; then
    # Bỏ 3 chữ số cuối trước khi tính: shell của Android chỉ tính được số 32-bit
    _zk="${ZSIZE%???}"
    ZSIZE_MB=$(( (_zk - (_zk / 128) * 3) / 1024 ))
  fi
  ui_print "- ZRAM: ${ZSIZE_MB} MB ($(cat /sys/block/zram0/comp_algorithm 2>/dev/null))"
fi

set_perm_recursive "$MODPATH/bin" 0 0 0755 0755
set_perm_recursive "$MODPATH/webroot" 0 0 0755 0644
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

DATA_DIR="/data/adb/ram_storage_opt"
CFG="$DATA_DIR/config.conf"
SNAP="$DATA_DIR/stock_snapshot.conf"
STATE="$DATA_DIR/state.conf"
mkdir -p "$DATA_DIR" 2>/dev/null

# Dừng tiến trình ART nền của bản < 2.5.0 (nếu còn)
if [ -f "$DATA_DIR/art_job.pid" ]; then
  _old_pid="$(tr -d ' \n\r' < "$DATA_DIR/art_job.pid" 2>/dev/null)"
  case "$_old_pid" in
    ''|*[!0-9]*) ;;
    *) case "$(cat "/proc/$_old_pid/cmdline" 2>/dev/null | tr '\0' ' ')" in *ramopt*|*ram_storage*) kill "$_old_pid" 2>/dev/null ;; esac ;;
  esac
fi
rm -f "$DATA_DIR/art_job.pid" "$DATA_DIR/art_job.state" 2>/dev/null

if [ ! -f "$CFG" ]; then
  cat <<'EOF' > "$CFG"
PROFILE=balanced
LANG_UI=auto
MGLRU=auto
PHANTOM_FIX=0
IO_SCHED=auto
ZRAM_CUSTOM=0
ZRAM_SIZE_GB=12
ZRAM_ALGO=lz4
PURE_RAM_V25=1
CFG_VER=27
EOF
  # Cài mới: không có cờ nào của bản cũ cần xóa
  [ -f "$STATE" ] || echo "DC_CLEAN=1" > "$STATE"
  ui_print "- $(t 'Đã tạo cấu hình mặc định, chế độ Cân bằng' 'Created the default configuration, Balanced profile' '已创建默认配置，均衡模式' 'Создана конфигурация по умолчанию, профиль «Баланс»')"
else
  # Bản < 2.5.0 từng đổi tốc độ hoạt ảnh: trả về mức gốc đúng một lần
  if ! grep -q '^PURE_RAM_V25=1$' "$CFG" 2>/dev/null; then
    _old_anim="$(grep '^ANIM_SCALE=' "$CFG" 2>/dev/null | head -n 1 | cut -d= -f2)"
    if [ -n "$_old_anim" ] && [ "$_old_anim" != "stock" ] && command -v settings >/dev/null 2>&1; then
      _stk() { _v="$(grep "^$1=" "$SNAP" 2>/dev/null | head -n 1 | cut -d= -f2)"; printf '%s' "${_v:-1.0}"; }
      settings put global window_animation_scale "$(_stk STK_ANIM_WIN)" >/dev/null 2>&1
      settings put global transition_animation_scale "$(_stk STK_ANIM_TRANS)" >/dev/null 2>&1
      settings put global animator_duration_scale "$(_stk STK_ANIM_DUR)" >/dev/null 2>&1
    fi
    grep -v -E '^(CPU_OPT|GPU_OPT|NET_OPT|ANIM_SCALE|OPT_DEFAULTS_V22|PURE_RAM_V25)=' "$CFG" > "${CFG}.tmp" 2>/dev/null
    [ -s "${CFG}.tmp" ] && mv "${CFG}.tmp" "$CFG" 2>/dev/null
    rm -f "${CFG}.tmp" 2>/dev/null
    echo "PURE_RAM_V25=1" >> "$CFG"
  fi
  ui_print "- $(t 'Giữ nguyên chế độ và tùy chọn bạn đang dùng' 'Kept your current profile and options' '已保留当前模式与选项' 'Текущий профиль и настройки сохранены')"

  # Nâng cấp từ bản ≤ 2.6.3: đánh dấu là kernel đang mang giá trị do bản cũ đặt, để sau khi khởi động mềm
  # module trả chúng về gốc thay vì lưu nhầm thành thông số gốc của máy
  if [ -f "$SNAP" ] && ! grep -q '^SNAP_BOOT=' "$SNAP" 2>/dev/null; then
    _boot="$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)"
    if [ -n "$_boot" ]; then
      grep -v '^LEGACY_BOOT=' "$STATE" > "${STATE}.tmp" 2>/dev/null
      echo "LEGACY_BOOT=$_boot" >> "${STATE}.tmp"
      mv "${STATE}.tmp" "$STATE" 2>/dev/null
    fi
    if ! grep -q '^CFG_VER=27$' "$CFG" 2>/dev/null && grep -q '^MGLRU=1$' "$CFG" 2>/dev/null; then
      ui_print "- $(t 'MGLRU giờ theo máy gốc. Muốn bật thì chọn lại trong WebUI' 'MGLRU now follows the stock setting. Turn it on in the WebUI if you want it' 'MGLRU 现跟随系统默认，如需开启请在 WebUI 中选择' 'MGLRU теперь как в системе. Включить можно в WebUI')"
    fi
  fi
fi

ui_print ""
ui_print "=== $(t 'Có gì mới' 'What is new' '更新内容' 'Что нового') ==="
ui_print "+ $(t 'Giữ sẵn nhiều RAM trống hơn, để app và giao diện ít phải đứng chờ dọn RAM' 'More free RAM is kept ready, so apps and the UI wait less often for memory to be freed' '预留更多空闲内存，减少应用和界面等待内存回收' 'Больше свободной ОЗУ наготове: приложения и интерфейс реже ждут освобождения памяти')"
ui_print "+ $(t 'Mức swap giờ mới thật sự tới được các app (bản cũ đặt nhầm chỗ)' 'Swappiness now really reaches the apps (older versions set it in the wrong place)' 'swappiness 现在真正作用于应用（旧版设置位置有误）' 'swappiness теперь действительно действует на приложения (раньше задавалась не там)')"
ui_print "+ $(t 'Trả về mức của hãng: MGLRU, THP, đọc trước, hàng đợi I/O' 'Back to the vendor values: MGLRU, THP, read-ahead, I/O queue' '恢复厂商设置：MGLRU、THP、预读、I/O 队列' 'Возвращены заводские: MGLRU, THP, упреждающее чтение, очередь I/O')"
ui_print "+ $(t 'WebUI đếm số lần giao diện phải chờ RAM, để bạn tự so các chế độ' 'The WebUI counts how often the UI had to wait for RAM, so you can compare profiles' 'WebUI 统计界面等待内存的次数，便于比较各模式' 'WebUI считает, сколько раз интерфейс ждал ОЗУ: профили можно сравнить')"
ui_print ""
ui_print "- $(t 'Khởi động lại để áp dụng (khởi động mềm cũng được)' 'Reboot to apply (a soft reboot is enough)' '重启后生效（软重启即可）' 'Перезагрузите для применения (достаточно мягкой)')"
ui_print "================================================"
