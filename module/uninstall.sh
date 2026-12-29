#!/system/bin/sh
# uninstall.sh — Trả máy về như trước khi cài (@huyzxr)
# Trình quản lý root chạy file này ở lần khởi động kế tiếp, lúc Android chưa lên.
# Vì vậy thông số kernel được trả ngay, còn phần cài đặt Android thì chờ hệ thống lên rồi mới trả.

MODDIR="${0%/*}"
ENGINE="$MODDIR/bin/ramopt.sh"
DATA_DIR="/data/adb/ram_storage_opt"

# Module ghi lại những gì chính nó đã đổi; chỉ hoàn trả đúng những mục đó
saved() { grep "^$2=" "$DATA_DIR/$1" 2>/dev/null | tail -n 1 | cut -d= -f2-; }
CACHED_SET="$(saved state.conf CACHED_SET)"
PHANTOM_SET="$(saved state.conf PHANTOM_SET)"
PHANTOM_PREV="$(saved state.conf PHANTOM_PREV)"
OLD_FLAGS=0
if [ "$(saved state.conf DC_CLEAN)" != "1" ]; then
  # Bản này chưa kịp chạy lần nào: cài đặt Android vẫn là của bản cũ (≤ 2.6.3)
  OLD_FLAGS=1
  [ "$(saved config.conf PHANTOM_FIX)" = "1" ] && PHANTOM_SET=1
fi

[ -f "$ENGINE" ] && /system/bin/sh "$ENGINE" restore_kernel >/dev/null 2>&1
rm -rf "$DATA_DIR" 2>/dev/null

if [ -n "$CACHED_SET" ] || [ "$PHANTOM_SET" = "1" ] || [ "$OLD_FLAGS" = "1" ]; then
  (
    i=0
    while [ "$i" -lt 150 ]; do
      if [ "$(getprop sys.boot_completed)" = "1" ] && settings get global device_provisioned; then break; fi
      sleep 2
      i=$((i + 1))
    done
    sleep 5
    if [ -n "$CACHED_SET" ] || [ "$OLD_FLAGS" = "1" ]; then
      cmd device_config clear_override activity_manager max_cached_processes
      cmd device_config delete activity_manager max_cached_processes
    fi
    if [ "$OLD_FLAGS" = "1" ]; then
      cmd device_config delete activity_manager use_oom_re_ranking
      cmd device_config delete activity_manager max_phantom_processes
    fi
    if [ "$PHANTOM_SET" = "1" ]; then
      case "$PHANTOM_PREV" in
        ''|null) settings delete global settings_enable_monitor_phantom_procs ;;
        *) settings put global settings_enable_monitor_phantom_procs "$PHANTOM_PREV" ;;
      esac
    fi
  ) </dev/null >/dev/null 2>&1 &
fi
exit 0
