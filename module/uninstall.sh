#!/system/bin/sh
# uninstall.sh — Khôi phục toàn bộ thông số gốc và dọn sạch cấu hình (@huyzxr)

MODDIR="${0%/*}"
ENGINE="$MODDIR/bin/ramopt.sh"
DATA_DIR="/data/adb/ram_storage_opt"

if [ -f "$ENGINE" ]; then
  sh "$ENGINE" apply stock >/dev/null 2>&1 || true
fi

# Khôi phục các thiết lập device_config / settings an toàn
cmd device_config delete activity_manager max_cached_processes >/dev/null 2>&1 || true
cmd device_config delete activity_manager use_oom_re_ranking >/dev/null 2>&1 || true
cmd device_config delete activity_manager max_phantom_processes >/dev/null 2>&1 || true
settings delete global settings_enable_monitor_phantom_procs >/dev/null 2>&1 || true

# Xóa thư mục cấu hình & log của module
rm -rf "$DATA_DIR" 2>/dev/null || true
