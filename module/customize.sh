#!/system/bin/sh
# customize.sh — RAM & Storage Optimizer v2.6.0 (@huyzxr) · VI / EN / 中文 / RU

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
ui_print "  RAM & Storage Optimizer v2.6.0 (VI/EN/中文/RU)"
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
  ui_print "- $(t 'Đã tạo cấu hình mặc định thuần RAM & Bộ nhớ v2.6.0' 'Created pure RAM & Storage v2.6.0 default config' '已创建 v2.6.0 纯净内存与存储默认配置' 'Создана чистая конфигурация RAM и памяти v2.6.0')"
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
    ui_print "- $(t 'Đã dọn cấu hình cũ lên v2.6.0 thuần RAM & Bộ nhớ (giữ nguyên Profile/ZRAM/Ngôn ngữ)' 'Migrated existing config to pure RAM & Storage v2.6.0 (preserved Profile/ZRAM/Language)' '已清理旧配置并迁移至 v2.6.0 纯净内存与存储版（保留模式/ZRAM/语言）' 'Конфигурация обновлена до v2.6.0 (сохранены профиль/ZRAM/язык)')"
  else
    ui_print "- $(t 'Giữ nguyên cấu hình người dùng hiện tại' 'Preserved your existing configuration' '已保留当前自定义配置' 'Текущие настройки сохранены')"
  fi
  grep -q '^LANG_UI=' "$CFG" 2>/dev/null || echo "LANG_UI=auto" >> "$CFG"
  grep -q '^OOM_RANKER=' "$CFG" 2>/dev/null || echo "OOM_RANKER=1" >> "$CFG"
fi

ui_print ""
ui_print "=== $(t 'MỚI TRONG v2.6.0' 'NEW IN v2.6.0' 'v2.6.0 更新亮点' 'НОВОЕ В v2.6.0') ==="
ui_print "+ $(t 'Tối ưu chống khựng mở app toàn diện: compaction_proactiveness=0, swappiness 55 / vfs_cache 50, dm-* read_ahead 256 KB & tự động thích ứng theo dung lượng RAM (6/8/12+ GB)' 'Zero-Stall App-Launch VM tuning: compaction_proactiveness=0, swappiness 55 / vfs_cache 50, dm-* 256 KB read-ahead & automatic RAM-tier scaling (6/8/12+ GB)' '全面消除应用冷启动卡顿：compaction_proactiveness=0、swappiness 55 / vfs_cache 50、dm-* 256 KB 预读及按内存容量自动适配（6/8/12+ GB）' 'Анти-статтер тюнинг запуска: compaction=0, swappiness 55 / vfs 50, dm-* 256 КБ и автоадаптация под объём ОЗУ (6/8/12+ ГБ)')"
ui_print "+ $(t 'Bật CacheOomRanker (use_oom_re_ranking) & mở rộng max_cached_processes (128/256 trên máy ≥10 GB RAM) giúp tăng mạnh tỷ lệ Hot Start' 'Enables Android CacheOomRanker (use_oom_re_ranking) & expands max_cached_processes (128/256 on 10 GB+ RAM) for faster Hot Starts' '启用 Android CacheOomRanker（use_oom_re_ranking）并提升后台缓存上限（≥10 GB 运存 128/256），显著提高热启动率' 'Включён Android CacheOomRanker и расширен max_cached_processes (128/256 при ≥10 ГБ ОЗУ) для мгновенного горячего старта')"
ui_print "+ $(t 'Bổ sung thẻ Tác giả GitHub (@huyzxr) với avatar cập nhật thời gian thực & liên kết mã nguồn ngay trong WebUI iOS Liquid Glass' 'Added live GitHub Author card (@huyzxr) with real-time avatar sync & open-source links inside the iOS Liquid Glass WebUI' '在 iOS 液态玻璃 WebUI 中新增 GitHub 作者卡片（@huyzxr 实时头像同步）与开源仓库入口' 'Добавлена карточка автора GitHub (@huyzxr) с аватаром в реальном времени и ссылками на исходный код в WebUI')"
ui_print "================================================"
