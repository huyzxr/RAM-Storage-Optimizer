#!/system/bin/sh
# customize.sh — RAM & Storage Optimizer v2.6.1 (@huyzxr) · VI / EN / 中文 / RU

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
ui_print "  RAM & Storage Optimizer v2.6.1 (VI/EN/中文/RU)"
ui_print "  iOS Liquid Glass UI · Zero-Stall RAM & Storage"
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
SNAP="$DATA_DIR/stock_snapshot.conf"
mkdir -p "$DATA_DIR" 2>/dev/null

# Dừng tiến trình ART nền cũ (nếu có từ bản < 2.5.0) và dọn file tạm
if [ -f "$DATA_DIR/art_job.pid" ]; then
  _old_pid="$(cat "$DATA_DIR/art_job.pid" 2>/dev/null | tr -d ' \n\r')"
  case "$_old_pid" in
    ''|*[!0-9]*) ;;
    *) kill "$_old_pid" 2>/dev/null || true ;;
  esac
fi
rm -f "$DATA_DIR/art_job.pid" "$DATA_DIR/art_job.state" 2>/dev/null || true

# Cấu hình thuần tối ưu RAM, ZRAM & Bộ nhớ lưu trữ UFS/F2FS
if [ ! -f "$CFG" ]; then
  cat <<'EOF' > "$CFG"
PROFILE=balanced
LANG_UI=auto
MGLRU=1
VMA_RA_OFF=1
OOM_RANKER=1
PHANTOM_FIX=0
IO_SCHED=auto
ZRAM_CUSTOM=0
ZRAM_SIZE_GB=12
ZRAM_ALGO=lz4
PURE_RAM_V25=1
EOF
  ui_print "- $(t 'Đã tạo cấu hình mặc định thuần RAM & Bộ nhớ v2.6.1' 'Created pure RAM & Storage v2.6.1 default config' '已创建 v2.6.1 纯净内存与存储默认配置' 'Создана чистая конфигурация RAM и памяти v2.6.1')"
else
  # Di chuyển 1 lần từ bản < 2.5.0: gỡ bỏ khóa tăng độ mượt cũ (CPU/GPU/TCP/Anim)
  if ! grep -q '^PURE_RAM_V25=1$' "$CFG" 2>/dev/null; then
    _old_anim="$(grep '^ANIM_SCALE=' "$CFG" 2>/dev/null | head -n 1 | cut -d= -f2)"
    if [ -n "$_old_anim" ] && [ "$_old_anim" != "stock" ] && command -v settings >/dev/null 2>&1; then
      _aw="1.0"; _at="1.0"; _ad="1.0"
      if [ -f "$SNAP" ]; then
        _v="$(grep '^STK_ANIM_WIN=' "$SNAP" 2>/dev/null | head -n 1 | cut -d= -f2)"; [ -n "$_v" ] && _aw="$_v"
        _v="$(grep '^STK_ANIM_TRANS=' "$SNAP" 2>/dev/null | head -n 1 | cut -d= -f2)"; [ -n "$_v" ] && _at="$_v"
        _v="$(grep '^STK_ANIM_DUR=' "$SNAP" 2>/dev/null | head -n 1 | cut -d= -f2)"; [ -n "$_v" ] && _ad="$_v"
      fi
      settings put global window_animation_scale "$_aw" >/dev/null 2>&1 || true
      settings put global transition_animation_scale "$_at" >/dev/null 2>&1 || true
      settings put global animator_duration_scale "$_ad" >/dev/null 2>&1 || true
    fi
    grep -v -E '^(CPU_OPT|GPU_OPT|NET_OPT|ANIM_SCALE|OPT_DEFAULTS_V22|PURE_RAM_V25)=' "$CFG" > "${CFG}.tmp" 2>/dev/null || true
    mv "${CFG}.tmp" "$CFG" 2>/dev/null || true
    echo "PURE_RAM_V25=1" >> "$CFG"
    ui_print "- $(t 'Đã dọn cấu hình cũ lên v2.6.1 thuần RAM & Bộ nhớ (giữ nguyên Profile/ZRAM/Ngôn ngữ)' 'Migrated existing config to pure RAM & Storage v2.6.1 (preserved Profile/ZRAM/Language)' '已清理旧配置并迁移至 v2.6.1 纯净内存与存储版（保留模式/ZRAM/语言）' 'Конфигурация обновлена до v2.6.1 (сохранены профиль/ZRAM/язык)')"
  else
    ui_print "- $(t 'Giữ nguyên cấu hình người dùng hiện tại' 'Preserved your existing configuration' '已保留当前自定义配置' 'Текущие настройки сохранены')"
  fi
  grep -q '^LANG_UI=' "$CFG" 2>/dev/null || echo "LANG_UI=auto" >> "$CFG"
  grep -q '^OOM_RANKER=' "$CFG" 2>/dev/null || echo "OOM_RANKER=1" >> "$CFG"
fi

ui_print ""
ui_print "=== $(t 'MỚI TRONG v2.6.1' 'NEW IN v2.6.1' 'v2.6.1 更新亮点' 'НОВОЕ В v2.6.1') ==="
ui_print "+ $(t 'Low-Churn: Đa nhiệm swappiness 70 / 160 app nền, Gaming swappiness 60 — ZRAM bớt nén liên tục, đỡ tốn pin' 'Low-Churn: Multitask swappiness 70 / 160 cached apps, Gaming swappiness 60 — less constant ZRAM churn, better battery' '低换页：多任务 swappiness 70 / 160 后台，游戏 swappiness 60，ZRAM 不再持续压缩，更省电' 'Low-Churn: Многозадачность swappiness 70 / 160 приложений, Gaming 60 — меньше постоянного свопа, экономия батареи')"
ui_print "+ $(t 'Boost RAM không còn drop_caches / compact_memory (gây chậm mở lại app & khựng) — chỉ nén lại ZRAM' 'Boost RAM no longer runs drop_caches / compact_memory (slower relaunches & stalls) — ZRAM recompress only' '内存加速不再执行 drop_caches / compact_memory（导致重开变慢与卡顿），仅重压缩 ZRAM' 'Boost RAM без drop_caches / compact_memory (замедляли перезапуск и вызывали фризы) — только пересжатие ZRAM')"
ui_print "+ $(t 'dm-* read-ahead 128 KB (Cân bằng/Đa nhiệm) & Smart Trim chỉ dọn cache app khi /data còn < 10% trống' 'dm-* read-ahead 128 KB (Balanced/Multitask) & Smart Trim only clears app caches when /data < 10% free' 'dm-* 预读 128 KB（均衡/多任务），智能 Trim 仅在 /data 剩余 < 10% 时清理应用缓存' 'dm-* read-ahead 128 КБ (Баланс/Многозадачность) и умный Trim только при < 10% свободного места')"
ui_print "================================================"
