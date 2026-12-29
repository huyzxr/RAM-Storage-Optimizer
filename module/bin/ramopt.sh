#!/system/bin/sh
# ramopt.sh — Core engine cho RAM & Storage Optimizer v2.7.0 (@huyzxr)
# Tương thích POSIX /system/bin/sh (mksh 32-bit, toybox, busybox, Magisk, KernelSU, APatch)

# File do module tạo ra chỉ root đọc và ghi được
umask 077

MOD_VER="2.7.0"
DATA_DIR="/data/adb/ram_storage_opt"
CFG_FILE="$DATA_DIR/config.conf"
SNAP_FILE="$DATA_DIR/stock_snapshot.conf"
LOG_FILE="$DATA_DIR/runtime.log"
STATE_FILE="$DATA_DIR/state.conf"
GC_MARK="$DATA_DIR/gc_running"
MEMCG="/dev/memcg"
VM="/proc/sys/vm"
LRU="/sys/kernel/mm/lru_gen"
ZRAM="/sys/block/zram0"
STALL_NODE="/sys/rsc/mbd/slowpath_readable"
SWAP_HIGH=130         # swappiness của nhóm app ở chế độ Đa nhiệm

# Ưu tiên binary gốc Android trước, sau đó fallback busybox của KSU/APatch/Magisk
for _p in /system/bin /system/xbin /vendor/bin /data/adb/ksu/bin /data/adb/ap/bin /data/adb/magisk /usr/bin /bin; do
  if [ -d "$_p" ]; then
    case ":$PATH:" in
      *":$_p:"*) ;;
      *) PATH="${PATH:+$PATH:}$_p" ;;
    esac
  fi
done
export PATH

# Cấu hình mặc định
PROFILE="balanced"
LANG_UI="auto"
MGLRU="auto"          # auto = theo máy gốc, 0 = tắt, 1 = bật
PHANTOM_FIX="0"
IO_SCHED="auto"       # auto = theo máy gốc
ZRAM_CUSTOM="0"
ZRAM_SIZE_GB="12"
ZRAM_ALGO="lz4"
CFG_VER=""

# Trạng thái
LAST_CLEAN_TIME=""
LAST_TRIM_TIME=""
LAST_APPLY_TIME=""
APPLIED_BOOT=""       # lần khởi động kernel mà module đã đổi giá trị
LEGACY_BOOT=""        # lần khởi động kernel mà bản ≤ 2.6.3 đã đổi giá trị
GRP_SET=""            # swappiness module đang đặt cho các nhóm app (trống = chưa đụng)
CACHED_SET=""         # giới hạn app nền module đang đặt (trống = chưa đụng)
PHANTOM_SET=""        # 1 = chính module đã tắt giám sát tiến trình con
PHANTOM_PREV=""       # giá trị trước khi module đổi
DC_CLEAN=""           # 1 = đã xóa các cờ do bản cũ để lại
ST_KEY=""; ST_BOOT=""; ST_UP=""; ST_16=""; ST_33=""   # mốc đếm số lần khựng

FAILED=""             # các mục hệ thống không nhận trong lần áp dụng này

# mksh của Android không có printf dựng sẵn (mỗi lần gọi là một tiến trình toybox), nhưng có print
if [ -n "$KSH_VERSION" ]; then
  out() { print -nr -- "$1"; }
else
  out() { printf '%s' "$1"; }
fi

ensure_dirs() {
  [ -d "$DATA_DIR" ] || mkdir -p "$DATA_DIR" 2>/dev/null || true
}

# Ghi ra file tạm rồi đổi tên: đang ghi mà máy tắt thì file cũ vẫn còn nguyên
put_file() {
  cat > "$1.tmp" 2>/dev/null && mv -f "$1.tmp" "$1" 2>/dev/null
}

now_str() {
  date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "unknown"
}

log_msg() {
  ensure_dirs
  [ -w "$DATA_DIR" ] || return 0
  printf '[%s] %s\n' "$(now_str)" "$1" >> "$LOG_FILE" 2>/dev/null || true
  if [ -f "$LOG_FILE" ]; then
    _lines="$(wc -l < "$LOG_FILE" 2>/dev/null | tr -d ' ')"
    case "$_lines" in
      ''|*[!0-9]*) _lines=0 ;;
    esac
    if [ "$_lines" -gt 180 ]; then
      tail -n 150 "$LOG_FILE" > "${LOG_FILE}.tmp" 2>/dev/null && mv "${LOG_FILE}.tmp" "$LOG_FILE" 2>/dev/null || true
    fi
  fi
}

detect_sys_lang() {
  _loc="$(getprop persist.sys.locale 2>/dev/null)"
  [ -z "$_loc" ] && _loc="$(getprop persist.sys.language 2>/dev/null)"
  [ -z "$_loc" ] && _loc="$(getprop ro.product.locale 2>/dev/null)"
  case "$_loc" in
    vi*|VI*) out 'vi' ;;
    zh*|ZH*) out 'zh' ;;
    ru*|RU*) out 'ru' ;;
    *) out 'en' ;;
  esac
}

eff_lang() {
  case "$LANG_UI" in
    vi|en|zh|ru) out "$LANG_UI" ;;
    *) detect_sys_lang ;;
  esac
}

# Ngôn ngữ thông báo, tính một lần trong load_config để không gọi getprop cho từng câu
UI_L="en"
t() {
  case "$UI_L" in
    vi) out "$1" ;;
    zh) out "$3" ;;
    ru) out "$4" ;;
    *)  out "$2" ;;
  esac
}

# Chỉ nhận giá trị hợp lệ: dòng hỏng hoặc lạ bị bỏ qua, giữ mặc định
load_config() {
  [ -f "$CFG_FILE" ] && while IFS='=' read -r _k _v; do
    case "$_k=$_v" in
      PROFILE=balanced|PROFILE=multitask|PROFILE=gaming|PROFILE=stock) PROFILE="$_v" ;;
      LANG_UI=auto|LANG_UI=vi|LANG_UI=en|LANG_UI=zh|LANG_UI=ru) LANG_UI="$_v" ;;
      MGLRU=auto|MGLRU=0|MGLRU=1) MGLRU="$_v" ;;
      PHANTOM_FIX=0|PHANTOM_FIX=1) PHANTOM_FIX="$_v" ;;
      IO_SCHED=auto|IO_SCHED=vkyber|IO_SCHED=kyber|IO_SCHED=mq-deadline|IO_SCHED=bfq|IO_SCHED=none) IO_SCHED="$_v" ;;
      ZRAM_CUSTOM=0|ZRAM_CUSTOM=1) ZRAM_CUSTOM="$_v" ;;
      ZRAM_SIZE_GB=4|ZRAM_SIZE_GB=6|ZRAM_SIZE_GB=8|ZRAM_SIZE_GB=10|ZRAM_SIZE_GB=12|ZRAM_SIZE_GB=16) ZRAM_SIZE_GB="$_v" ;;
      ZRAM_ALGO=lz4|ZRAM_ALGO=zstd|ZRAM_ALGO=lzo-rle|ZRAM_ALGO=lzo) ZRAM_ALGO="$_v" ;;
      CFG_VER=*) CFG_VER="$_v" ;;
    esac
  done < "$CFG_FILE"
  # Bản ≤ 2.6.3 ghi sẵn MGLRU=1 cho mọi máy, không phải do người dùng chọn
  if [ "$CFG_VER" != "27" ] && [ "$MGLRU" = "1" ]; then MGLRU="auto"; fi
  UI_L="$(eff_lang)"
}

save_config() {
  ensure_dirs
  put_file "$CFG_FILE" <<EOF
PROFILE=$PROFILE
LANG_UI=$LANG_UI
MGLRU=$MGLRU
PHANTOM_FIX=$PHANTOM_FIX
IO_SCHED=$IO_SCHED
ZRAM_CUSTOM=$ZRAM_CUSTOM
ZRAM_SIZE_GB=$ZRAM_SIZE_GB
ZRAM_ALGO=$ZRAM_ALGO
PURE_RAM_V25=1
CFG_VER=27
EOF
}

load_state() {
  [ -f "$STATE_FILE" ] || return 0
  while IFS='=' read -r _k _v; do
    case "$_k" in
      LAST_CLEAN_TIME) LAST_CLEAN_TIME="$_v" ;;
      LAST_TRIM_TIME) LAST_TRIM_TIME="$_v" ;;
      LAST_APPLY_TIME) LAST_APPLY_TIME="$_v" ;;
      APPLIED_BOOT) APPLIED_BOOT="$_v" ;;
      LEGACY_BOOT) LEGACY_BOOT="$_v" ;;
      GRP_SET) GRP_SET="$_v" ;;
      CACHED_SET) CACHED_SET="$_v" ;;
      PHANTOM_SET) PHANTOM_SET="$_v" ;;
      PHANTOM_PREV) PHANTOM_PREV="$_v" ;;
      DC_CLEAN) DC_CLEAN="$_v" ;;
      ST_KEY) ST_KEY="$_v" ;;
      ST_BOOT) ST_BOOT="$_v" ;;
      ST_UP) ST_UP="$_v" ;;
      ST_16) ST_16="$_v" ;;
      ST_33) ST_33="$_v" ;;
    esac
  done < "$STATE_FILE"
}

save_state() {
  ensure_dirs
  put_file "$STATE_FILE" <<EOF
LAST_CLEAN_TIME=$LAST_CLEAN_TIME
LAST_TRIM_TIME=$LAST_TRIM_TIME
LAST_APPLY_TIME=$LAST_APPLY_TIME
APPLIED_BOOT=$APPLIED_BOOT
LEGACY_BOOT=$LEGACY_BOOT
GRP_SET=$GRP_SET
CACHED_SET=$CACHED_SET
PHANTOM_SET=$PHANTOM_SET
PHANTOM_PREV=$PHANTOM_PREV
DC_CLEAN=$DC_CLEAN
ST_KEY=$ST_KEY
ST_BOOT=$ST_BOOT
ST_UP=$ST_UP
ST_16=$ST_16
ST_33=$ST_33
EOF
}

# mksh (Android) đọc file bằng $(<file) không sinh tiến trình; shell khác dùng cat.
# Luôn gọi trong $(...) nên set -f / set -- không ảnh hưởng hàm gọi.
raw_node() {
  if [ -n "$KSH_VERSION" ]; then
    { _raw_v="$(<"$1")"; } 2>/dev/null
  else
    _raw_v="$(cat "$1" 2>/dev/null)"
  fi
}

read_node() {
  [ -r "$1" ] || return 1
  raw_node "$1"
  set -f
  set -- $_raw_v
  set +f
  out "$*"
}

write_node() {
  _path="$1"
  _val="$2"
  [ -e "$_path" ] || return 1
  printf '%s' "$_val" > "$_path" 2>/dev/null && return 0
  printf '%s\n' "$_val" > "$_path" 2>/dev/null && return 0
  return 1
}

add_failed() {
  case ", $FAILED, " in *", $1, "*) return 0 ;; esac
  FAILED="${FAILED:+$FAILED, }$1"
}

# Đặt giá trị rồi đọc lại để chắc hệ thống đã nhận. Giá trị trống = không rõ, bỏ qua.
# Đã đúng sẵn thì không ghi. Trả về 1 (và ghi vào FAILED) nếu hệ thống không nhận.
set_node() {
  [ -n "$2" ] && [ -e "$1" ] || return 0
  [ "$(read_node "$1")" = "$2" ] && return 0
  write_node "$1" "$2"
  [ "$(read_node "$1")" = "$2" ] && return 0
  add_failed "${1##*/}"
  return 1
}

extract_bracketed() {
  for _tok in $1; do
    case "$_tok" in
      \[*\])
        _tok="${_tok#\[}"
        _tok="${_tok%\]}"
        out "$_tok"
        return 0
        ;;
    esac
  done
  out ""
}

has_token() {
  _list="$1"
  _want="$2"
  for _tok in $_list; do
    _clean="${_tok#\[}"
    _clean="${_clean%\]}"
    if [ "$_clean" = "$_want" ]; then
      return 0
    fi
  done
  return 1
}

# "sda:vkyber sdb:none" + sda -> vkyber
list_get() {
  for _tok in $1; do
    if [ "${_tok%%:*}" = "$2" ]; then
      out "${_tok#*:}"
      return 0
    fi
  done
  return 1
}

# Số lớn hơn trong hai số; trống hoặc không phải số thì coi là 0
max_num() {
  _m1="$1"; _m2="$2"
  case "$_m1" in ''|*[!0-9]*) _m1=0 ;; esac
  case "$_m2" in ''|*[!0-9]*) _m2=0 ;; esac
  if [ "$_m1" -gt "$_m2" ]; then out "$_m1"; else out "$_m2"; fi
}

uptime_s() {
  read -r _up _rest < /proc/uptime 2>/dev/null
  out "${_up%%.*}"
}

current_boot() {
  read_node /proc/sys/kernel/random/boot_id
}

# =========================================================
# TỰ ĐỘNG DÒ PHẦN CỨNG (F2FS, UFS & CẢM BIẾN XUNG NHỊP)
# =========================================================
detect_data_mount() {
  if [ -d /data/media ] || [ -d /data/user ]; then
    out '/data'
  elif [ -d /data ] && df -k /data >/dev/null 2>&1; then
    out '/data'
  else
    out '/'
  fi
}

detect_f2fs_dev() {
  _mnt="$(detect_data_mount)"
  _src=""
  if [ -r /proc/mounts ]; then
    while read -r _dev _mp _fstype _rest; do
      if [ "$_mp" = "$_mnt" ] && [ "$_fstype" = "f2fs" ]; then
        _src="$_dev"
        break
      fi
    done < /proc/mounts
  fi
  if [ -n "$_src" ]; then
    _real="$(readlink -f "$_src" 2>/dev/null || echo "$_src")"
    _base="${_real##*/}"
    if [ -d "/sys/fs/f2fs/$_base" ]; then
      out "$_base"
      return 0
    fi
  fi
  for _d in /sys/fs/f2fs/dm-* /sys/fs/f2fs/sd* /sys/fs/f2fs/mmcblk*; do
    if [ -d "$_d" ] && [ -f "$_d/dirty_segments" ]; then
      out "${_d##*/}"
      return 0
    fi
  done
  :
}

detect_ufshc() {
  for _u in /sys/devices/platform/soc/*.ufshc /sys/devices/platform/*.ufshc; do
    if [ -d "$_u" ]; then
      out "$_u"
      return 0
    fi
  done
  :
}

detect_storage_blocks() {
  _out=""
  for _b in /sys/block/sd*; do
    [ -d "$_b/queue" ] || continue
    _rem="$(cat "$_b/removable" 2>/dev/null || echo 1)"
    [ "$_rem" = "0" ] || continue
    _out="${_out:+$_out }${_b##*/}"
  done
  if [ -z "$_out" ]; then
    for _b in /sys/block/mmcblk0 /sys/block/nvme0n1; do
      [ -d "$_b/queue" ] && _out="${_out:+$_out }${_b##*/}"
    done
  fi
  out "$_out"
}

# Chỉ dùng để đọc trạng thái xung trần CPU phục vụ khung giám sát nhiệt độ (không chỉnh CPU)
detect_cpu_policies() {
  P_LITTLE=""; P_BIG=""; P_PRIME=""
  _all=""
  for _n in 0 1 2 3 4 5 6 7 8 9 10 11; do
    if [ -d "/sys/devices/system/cpu/cpufreq/policy$_n" ]; then
      _all="${_all:+$_all }policy$_n"
    fi
  done
  set -- $_all
  P_LITTLE="$1"
  P_BIG="$2"
  # Nhân mạnh nhất luôn nằm ở cụm cuối (chip 4 cụm như Snapdragon 8 Gen 3 có 0, 2, 5, 7)
  [ $# -ge 3 ] && shift $(($# - 1)) && P_PRIME="$1"
}

hz_to_mhz() {
  _hz="$1"
  case "$_hz" in ''|*[!0-9]*) out '0'; return 0 ;; esac
  if [ "${#_hz}" -le 6 ]; then
    out '0'
  else
    out "${_hz%??????}"
  fi
}

get_fs_kb() {
  _target="$1"
  _raw="$(df -k "$_target" 2>/dev/null | sed '1d' | tr '\n' ' ')"
  set -- $_raw
  if [ $# -ge 5 ]; then
    _t="$2"; _u="$3"; _a="$4"; _p="${5%%%}"
    case "$_t$_u$_a" in
      ''|*[!0-9]*) out '0 0 0 0' ;;
      *) out "$_t $_u $_a $_p" ;;
    esac
  else
    out '0 0 0 0'
  fi
}

read_meminfo() {
  MEM_TOTAL_KB=0; MEM_FREE_KB=0; MEM_AVAIL_KB=0; MEM_BUFFERS_KB=0
  MEM_CACHED_KB=0; MEM_ACTIVE_KB=0; MEM_INACTIVE_KB=0; MEM_DIRTY_KB=0
  MEM_SLAB_RECLAIM_KB=0; MEM_SLAB_UNRECLAIM_KB=0; MEM_VITAL_KB=0
  MEM_ANON_KB=0; MEM_SHMEM_KB=0; SWAP_TOTAL_KB=0; SWAP_FREE_KB=0
  while IFS=': ' read -r _k _v _; do
    case "$_k" in
      MemTotal) MEM_TOTAL_KB="$_v" ;;
      MemFree) MEM_FREE_KB="$_v" ;;
      MemAvailable) MEM_AVAIL_KB="$_v" ;;
      Buffers) MEM_BUFFERS_KB="$_v" ;;
      Cached) MEM_CACHED_KB="$_v" ;;
      Active) MEM_ACTIVE_KB="$_v" ;;
      Inactive) MEM_INACTIVE_KB="$_v" ;;
      Dirty) MEM_DIRTY_KB="$_v" ;;
      SReclaimable) MEM_SLAB_RECLAIM_KB="$_v" ;;
      SUnreclaim) MEM_SLAB_UNRECLAIM_KB="$_v" ;;
      Vital) MEM_VITAL_KB="$_v" ;;
      AnonPages) MEM_ANON_KB="$_v" ;;
      Shmem) MEM_SHMEM_KB="$_v" ;;
      SwapTotal) SWAP_TOTAL_KB="$_v" ;;
      SwapFree) SWAP_FREE_KB="$_v" ;;
    esac
  done < /proc/meminfo 2>/dev/null
  MEM_USED_KB=$((MEM_TOTAL_KB - MEM_AVAIL_KB))
  [ "$MEM_USED_KB" -lt 0 ] && MEM_USED_KB=0
  SWAP_USED_KB=$((SWAP_TOTAL_KB - SWAP_FREE_KB))
  [ "$SWAP_USED_KB" -lt 0 ] && SWAP_USED_KB=0
}

# Chuyển byte lớn sang KiB an toàn với mksh 32-bit trên Android (tránh tràn 2^31-1)
bytes_to_kb() {
  _b="$1"
  case "$_b" in ''|*[!0-9]*) out '0'; return 0 ;; esac
  if [ "${#_b}" -le 3 ]; then
    out '0'
    return 0
  fi
  _k1000="${_b%???}"
  _k1000="${_k1000#"${_k1000%%[!0]*}"}"
  [ -z "$_k1000" ] && _k1000=0
  out "$((_k1000 - (_k1000 / 128) * 3))"
}

gb_to_bytes() {
  case "$1" in
    4)  out '4294967296' ;;
    6)  out '6442450944' ;;
    8)  out '8589934592' ;;
    10) out '10737418240' ;;
    12) out '12884901888' ;;
    16) out '17179869184' ;;
    *)  out '0' ;;
  esac
}

read_zram_mm() {
  ZRAM_ORIG_BYTES=0; ZRAM_COMPR_BYTES=0; ZRAM_MEM_USED_BYTES=0
  ZRAM_SAME_PAGES=0; ZRAM_HUGE_PAGES=0; ZRAM_RATIO_X100=0
  if [ -r /sys/block/zram0/mm_stat ]; then
    read -r ZRAM_ORIG_BYTES ZRAM_COMPR_BYTES ZRAM_MEM_USED_BYTES _lim _max ZRAM_SAME_PAGES _comp ZRAM_HUGE_PAGES _rest < /sys/block/zram0/mm_stat
    _orig_kb="$(bytes_to_kb "$ZRAM_ORIG_BYTES")"
    _compr_kb="$(bytes_to_kb "$ZRAM_COMPR_BYTES")"
    if [ "$_compr_kb" -gt 0 ]; then
      if [ "$_orig_kb" -gt 20000000 ]; then
        _c10=$((_compr_kb / 10))
        [ "$_c10" -gt 0 ] && ZRAM_RATIO_X100=$(( (_orig_kb / 10) * 100 / _c10 ))
      else
        ZRAM_RATIO_X100=$(( (_orig_kb * 100) / _compr_kb ))
      fi
    fi
  fi
}
# =========================================================
# 1. LƯU THÔNG SỐ GỐC CỦA MÁY
# Lưu lại mỗi lần kernel khởi động, trước khi module đổi bất cứ giá trị nào.
# Khởi động mềm không đặt lại kernel nên không được lưu lại lúc đó (sẽ lưu nhầm giá trị của module).
# =========================================================
snap_get() {
  [ -f "$SNAP_FILE" ] || return 1
  _sv=""
  while IFS='=' read -r _k _v; do
    [ "$_k" = "$1" ] && _sv="$_v"
  done < "$SNAP_FILE"
  out "$_sv"
}

# "sda:vkyber sdb:vkyber" và "sda:96 sdb:96"
snap_scheds() {
  _so=""
  for _b in $(detect_storage_blocks); do
    _sc="$(extract_bracketed "$(read_node "/sys/block/$_b/queue/scheduler")")"
    [ -n "$_sc" ] && _so="${_so:+$_so }$_b:$_sc"
  done
  out "$_so"
}

snap_depths() {
  _so=""
  for _b in $(detect_storage_blocks); do
    _sc="$(read_node "/sys/block/$_b/queue/nr_requests")"
    [ -n "$_sc" ] && _so="${_so:+$_so }$_b:$_sc"
  done
  out "$_so"
}

take_snapshot() {
  put_file "$SNAP_FILE" <<EOF
SNAP_BOOT=$_boot
STK_SWAPPINESS=$(read_node $VM/swappiness)
STK_APPS_SWAP=$(read_node $MEMCG/apps/memory.swappiness)
STK_VFS_CACHE=$(read_node $VM/vfs_cache_pressure)
STK_DIRTY_RATIO=$(read_node $VM/dirty_ratio)
STK_DIRTY_BG=$(read_node $VM/dirty_background_ratio)
STK_DIRTY_EXPIRE=$(read_node $VM/dirty_expire_centisecs)
STK_DIRTY_WB=$(read_node $VM/dirty_writeback_centisecs)
STK_MIN_FREE=$(read_node $VM/min_free_kbytes)
STK_WM_SCALE=$(read_node $VM/watermark_scale_factor)
STK_MGLRU_EN=$(read_node $LRU/enabled)
STK_MGLRU_TTL=$(read_node $LRU/min_ttl_ms)
STK_SCHEDS=$(snap_scheds)
STK_DEPTHS=$(snap_depths)
EOF
}

# Bản cũ chưa bao giờ đụng tới nhóm app, nên giá trị nhóm app đọc lúc này vẫn là giá trị gốc
extend_legacy_snapshot() {
  _old_sched="$(snap_get STK_UFS_SCHED)"
  _old_depth="$(snap_get STK_UFS_NR)"
  _so=""; _do=""
  for _b in $(detect_storage_blocks); do
    [ -n "$_old_sched" ] && _so="${_so:+$_so }$_b:$_old_sched"
    [ -n "$_old_depth" ] && _do="${_do:+$_do }$_b:$_old_depth"
  done
  cat >> "$SNAP_FILE" 2>/dev/null <<EOF
STK_APPS_SWAP=$(read_node $MEMCG/apps/memory.swappiness)
STK_SCHEDS=$_so
STK_DEPTHS=$_do
SNAP_BOOT=$_boot
EOF
}

cmd_snapshot() {
  ensure_dirs
  load_state
  _boot="$(current_boot)"
  if [ ! -f "$SNAP_FILE" ]; then
    # Module đã đổi giá trị mà bản lưu bị mất: không lưu nhầm giá trị của module thành giá trị gốc
    if [ -n "$_boot" ] && [ "$APPLIED_BOOT" = "$_boot" ]; then return 1; fi
    take_snapshot
    log_msg "Saved stock values."
    return 0
  fi

  _sb="$(snap_get SNAP_BOOT)"
  if [ -z "$_boot" ] || [ "$_sb" = "$_boot" ]; then return 0; fi

  if [ -z "$_sb" ]; then
    # Bản lưu của ≤ 2.6.3. Nếu kernel đang mang giá trị do bản cũ đặt thì giữ bản lưu, chỉ bổ sung.
    _ov="$(snap_get STK_VFS_CACHE)"
    if [ -z "$LEGACY_BOOT" ] && [ -n "$LAST_APPLY_TIME" ] && [ "$(read_node $VM/vfs_cache_pressure)" != "$_ov" ]; then
      LEGACY_BOOT="$_boot"
      save_state
    fi
    if [ "$LEGACY_BOOT" = "$_boot" ]; then
      extend_legacy_snapshot
      log_msg "Kept stock values saved by an older version, added app group values."
      return 0
    fi
  fi
  if [ "$APPLIED_BOOT" = "$_boot" ]; then return 0; fi

  # Kernel vừa khởi động lại: mọi giá trị đang là của máy
  GRP_SET=""
  LEGACY_BOOT=""
  save_state
  take_snapshot
  log_msg "New boot: saved stock values again."
}

load_snapshot() {
  STK_SWAPPINESS=""; STK_APPS_SWAP=""; STK_VFS_CACHE=""
  STK_DIRTY_RATIO=""; STK_DIRTY_BG=""; STK_DIRTY_EXPIRE=""; STK_DIRTY_WB=""
  STK_MIN_FREE=""; STK_WM_SCALE=""; STK_MGLRU_EN=""; STK_MGLRU_TTL=""; STK_SCHEDS=""; STK_DEPTHS=""
  # Chỉ có trong bản lưu của ≤ 2.6.3, dùng để trả các mục mà bản này không còn chỉnh
  STK_WM_BOOST=""; STK_PAGE_CLUSTER=""; STK_COMPACT_PROACT=""; STK_STAT_INTERVAL=""; STK_VMA_RA=""
  STK_UFS_RA=""; STK_UFS_IOSTATS=""; STK_DM_RA=""; STK_F2FS_IOSTAT=""; STK_F2FS_RAM_THRESH=""

  [ -f "$SNAP_FILE" ] || return 0
  while IFS='=' read -r _k _v; do
    case "$_k" in
      STK_SWAPPINESS) STK_SWAPPINESS="$_v" ;;
      STK_APPS_SWAP) STK_APPS_SWAP="$_v" ;;
      STK_VFS_CACHE) STK_VFS_CACHE="$_v" ;;
      STK_DIRTY_RATIO) STK_DIRTY_RATIO="$_v" ;;
      STK_DIRTY_BG) STK_DIRTY_BG="$_v" ;;
      STK_DIRTY_EXPIRE) STK_DIRTY_EXPIRE="$_v" ;;
      STK_DIRTY_WB) STK_DIRTY_WB="$_v" ;;
      STK_MIN_FREE) STK_MIN_FREE="$_v" ;;
      STK_WM_SCALE) STK_WM_SCALE="$_v" ;;
      STK_MGLRU_EN) STK_MGLRU_EN="$_v" ;;
      STK_MGLRU_TTL) STK_MGLRU_TTL="$_v" ;;
      STK_SCHEDS) STK_SCHEDS="$_v" ;;
      STK_DEPTHS) STK_DEPTHS="$_v" ;;
      STK_WM_BOOST) STK_WM_BOOST="$_v" ;;
      STK_PAGE_CLUSTER) STK_PAGE_CLUSTER="$_v" ;;
      STK_COMPACT_PROACT) STK_COMPACT_PROACT="$_v" ;;
      STK_STAT_INTERVAL) STK_STAT_INTERVAL="$_v" ;;
      STK_VMA_RA) STK_VMA_RA="$_v" ;;
      STK_UFS_RA) STK_UFS_RA="$_v" ;;
      STK_UFS_IOSTATS) STK_UFS_IOSTATS="$_v" ;;
      STK_DM_RA) STK_DM_RA="$_v" ;;
      STK_F2FS_IOSTAT) STK_F2FS_IOSTAT="$_v" ;;
      STK_F2FS_RAM_THRESH) STK_F2FS_RAM_THRESH="$_v" ;;
    esac
  done < "$SNAP_FILE"
}

# Bản ≤ 2.6.3 còn chỉnh các mục dưới đây; bản này để nguyên theo máy, nên trả về gốc đúng một lần
restore_legacy() {
  [ -n "$LEGACY_BOOT" ] && [ "$LEGACY_BOOT" = "$(current_boot)" ] || return 0
  set_node $VM/watermark_boost_factor "$STK_WM_BOOST"
  set_node $VM/page-cluster "$STK_PAGE_CLUSTER"
  set_node $VM/compaction_proactiveness "$STK_COMPACT_PROACT"
  set_node $VM/stat_interval "$STK_STAT_INTERVAL"
  set_node /sys/kernel/mm/swap/vma_ra_enabled "$STK_VMA_RA"
  for _b in $(detect_storage_blocks); do
    set_node "/sys/block/$_b/queue/nr_requests" "$(list_get "$STK_DEPTHS" "$_b")"
    set_node "/sys/block/$_b/queue/read_ahead_kb" "$STK_UFS_RA"
    set_node "/sys/block/$_b/queue/iostats" "$STK_UFS_IOSTATS"
  done
  for _dm in /sys/block/dm-*; do
    [ -d "$_dm/queue" ] || continue
    set_node "$_dm/queue/read_ahead_kb" "$STK_DM_RA"
    set_node "$_dm/queue/iostats" "$STK_UFS_IOSTATS"
  done
  _f2fs="$(detect_f2fs_dev)"
  if [ -n "$_f2fs" ]; then
    set_node "/sys/fs/f2fs/$_f2fs/iostat_enable" "$STK_F2FS_IOSTAT"
    set_node "/sys/fs/f2fs/$_f2fs/ram_thresh" "$STK_F2FS_RAM_THRESH"
  fi
  # Bản cũ ghi đè trang nhớ lớn (THP) mà không lưu mức gốc: kịch bản khởi động của Qualcomm đặt "always",
  # còn "defrag" thì hãng không đổi nên về mặc định của kernel
  _thp="/sys/kernel/mm/transparent_hugepage"
  if [ -n "$(getprop vendor.memory.min_free_kbytes 2>/dev/null)" ] && \
     grep -qs 'always > .*transparent_hugepage/enabled' /vendor/bin/init.kernel.post_boot-memory.sh; then
    write_node "$_thp/enabled" always
  fi
  write_node "$_thp/defrag" madvise
  LEGACY_BOOT=""
  log_msg "Returned settings that this version no longer changes to their stock values."
}

# =========================================================
# 2. THAM SỐ TỪNG CHẾ ĐỘ
# Chỉ đổi những gì có lý do rõ ràng, còn lại để nguyên theo máy:
#  - watermark_scale_factor: tài liệu kernel khuyên tăng khi có nhiều lượt "direct reclaim"
#    (luồng phải tự dọn RAM rồi mới được cấp) và kswapd vừa ngủ đã phải dậy.
#  - swappiness: tính theo nhóm app. Không hạ xuống dưới mức gốc, vì hạ là bỏ bớt mã app khỏi RAM.
#  - min_free_kbytes: phần dự trữ cuối cùng cho luồng giao diện và trình điều khiển.
#  - vfs_cache_pressure: giữ thông tin tên file lâu hơn, bớt đọc lại từ UFS khi mở app.
#  - dirty_*: bắt đầu ghi nền sớm hơn để mỗi đợt ghi nhỏ hơn (Gaming thì ghi thưa hơn).
#  - MGLRU và bộ lập lịch I/O: theo máy gốc, trừ khi người dùng tự chọn.
# =========================================================
load_profile_params() {
  read_meminfo
  P_SWAP=""            # trống = mức gốc
  P_MAX_CACHED=""      # trống = không đụng
  P_VFS="$STK_VFS_CACHE"
  P_DIRTY="$STK_DIRTY_RATIO"; P_DIRTY_BG="$STK_DIRTY_BG"
  P_EXPIRE="$STK_DIRTY_EXPIRE"; P_WB="$STK_DIRTY_WB"
  P_MINFREE="$STK_MIN_FREE"; P_WMSCALE="$STK_WM_SCALE"
  [ "$PROFILE" = "stock" ] && return 0

  # Làm tròn lên: MemTotal luôn hụt so với dung lượng thật (máy 8 GB báo khoảng 7,3 GB)
  _ram_gb=$(( (MEM_TOTAL_KB + 1048575) / 1048576 ))
  [ "$_ram_gb" -lt 1 ] && _ram_gb=8

  P_VFS=50
  _dr=15; _db=3; _de=300; _dw=500
  case "$PROFILE" in
    multitask)
      _wm=120; _mf=0
      P_SWAP="$SWAP_HIGH"
      if [ "$_ram_gb" -ge 10 ]; then P_MAX_CACHED=160
      elif [ "$_ram_gb" -ge 8 ]; then P_MAX_CACHED=128
      else P_MAX_CACHED=96; fi
      ;;
    gaming)
      _wm=200; _mf=32768
      _dr=20; _db=5; _de=500; _dw=1000
      ;;
    *)
      _wm=150; _mf=24576
      if [ "$_ram_gb" -ge 10 ]; then P_MAX_CACHED=128
      elif [ "$_ram_gb" -ge 8 ]; then P_MAX_CACHED=96
      else P_MAX_CACHED=64; fi
      ;;
  esac

  # Máy đặt giới hạn ghi bẩn theo byte (tỉ lệ = 0) thì không đụng: ghi tỉ lệ sẽ xóa mất mức theo byte
  case "$STK_DIRTY_RATIO" in ''|0) ;; *) P_DIRTY="$_dr" ;; esac
  case "$STK_DIRTY_BG" in ''|0) ;; *) P_DIRTY_BG="$_db" ;; esac
  P_EXPIRE="$_de"; P_WB="$_dw"

  # Không bao giờ thấp hơn mức gốc của máy (không rõ mức gốc thì lấy mức đang chạy)
  P_MINFREE="$(max_num "$_mf" "${STK_MIN_FREE:-$(read_node $VM/min_free_kbytes)}")"
  [ "$P_MINFREE" = "0" ] && P_MINFREE=""

  # Vùng RAM trống kswapd giữ sẵn = 2 x scale / 10000 tổng RAM. Chặn ở ~560 MB:
  # kernel vivo cho kswapd ngủ khi đã trống 600 MB, đặt cao hơn không thêm tác dụng.
  if [ "$MEM_TOTAL_KB" -gt 1048576 ]; then
    _cap=$((2800000 / (MEM_TOTAL_KB / 1024)))
    [ "$_wm" -gt "$_cap" ] && _wm="$_cap"
  fi
  P_WMSCALE="$(max_num "$_wm" "${STK_WM_SCALE:-$(read_node $VM/watermark_scale_factor)}")"
}

# =========================================================
# 3. ÁP DỤNG TỪNG PHẦN
# =========================================================
apply_vm() {
  set_node $VM/vfs_cache_pressure "$P_VFS"
  set_node $VM/dirty_ratio "$P_DIRTY"
  set_node $VM/dirty_background_ratio "$P_DIRTY_BG"
  set_node $VM/dirty_expire_centisecs "$P_EXPIRE"
  set_node $VM/dirty_writeback_centisecs "$P_WB"
  set_node $VM/min_free_kbytes "$P_MINFREE"
  set_node $VM/watermark_scale_factor "$P_WMSCALE"
}

# Android xếp app vào các nhóm bộ nhớ /dev/memcg/apps/<tên gói>, và kernel dùng swappiness riêng của
# từng nhóm. Ghi vm.swappiness chỉ đổi nhóm gốc (gần như trống), app không nhận được.
apply_swappiness() {
  _apps="$MEMCG/apps"
  if [ ! -e "$_apps/memory.swappiness" ]; then
    set_node $VM/swappiness "${P_SWAP:-$STK_SWAPPINESS}"
    return $?
  fi
  set_node $VM/swappiness "$STK_SWAPPINESS"

  _want="${P_SWAP:-$STK_APPS_SWAP}"
  [ -n "$_want" ] && [ -n "$STK_APPS_SWAP" ] || return 0
  # Mức $SWAP_HIGH chỉ module mới đặt: nhận ra được cả khi file trạng thái bị mất
  if [ -z "$GRP_SET" ] && [ "$STK_APPS_SWAP" != "$SWAP_HIGH" ] && \
     [ "$(read_node "$_apps/memory.swappiness")" = "$SWAP_HIGH" ]; then GRP_SET="$SWAP_HIGH"; fi
  # Chưa từng đổi và cũng không cần đổi
  [ -z "$GRP_SET" ] && [ "$_want" = "$STK_APPS_SWAP" ] && return 0

  # Nhóm apps đứng đầu để app mở sau thừa hưởng giá trị mới
  for _g in "$_apps"/memory.swappiness "$_apps"/*/memory.swappiness "$_apps"/*/*/memory.swappiness; do
    # Launcher, SystemUI, system_server và camera: luôn giữ mức gốc
    case "$_g" in "$_apps"/active_bg/*|"$_apps"/system_server/*|"$_apps"/camera/*) continue ;; esac
    # App vừa thoát thì nhóm của nó cũng mất
    { read -r _cur < "$_g"; } 2>/dev/null || continue
    [ "$_cur" = "$_want" ] && continue
    # Nhóm mang giá trị khác hẳn là do máy đặt riêng, để yên
    if [ "$_cur" = "$STK_APPS_SWAP" ] || [ "$_cur" = "$GRP_SET" ]; then
      write_node "$_g" "$_want"
    fi
  done
  if [ "$_want" = "$STK_APPS_SWAP" ]; then GRP_SET=""; else GRP_SET="$_want"; fi
  if [ "$(read_node "$_apps/memory.swappiness")" != "$_want" ]; then
    add_failed "swappiness"
    return 1
  fi
}

mglru_is_on() {
  case "$1" in ''|0|0x0|0x0000|n|N) return 1 ;; esac
  return 0
}

# Trên kernel vivo, luồng giao diện được thoát khỏi việc dọn RAM sau 1 ms, nhưng đoạn đó chỉ có trong
# kiểu quản lý RAM gốc, MGLRU không có. Vì vậy mặc định theo máy, không tự bật.
apply_mglru() {
  [ -e "$LRU/enabled" ] || return 0
  if [ "$PROFILE" != "stock" ] && [ "$MGLRU" != "auto" ]; then
    _want="$MGLRU"
  else
    [ -n "$STK_MGLRU_EN" ] || return 0
    if mglru_is_on "$STK_MGLRU_EN"; then _want=1; else _want=0; fi
  fi
  set_node "$LRU/min_ttl_ms" "$STK_MGLRU_TTL"

  _now=0; mglru_is_on "$(read_node "$LRU/enabled")" && _now=1
  [ "$_now" = "$_want" ] && return 0
  if [ "$_want" = "1" ]; then
    write_node "$LRU/enabled" 7 || write_node "$LRU/enabled" y
  else
    write_node "$LRU/enabled" 0
  fi
  _now=0; mglru_is_on "$(read_node "$LRU/enabled")" && _now=1
  [ "$_now" = "$_want" ] && return 0
  add_failed "MGLRU"
  return 1
}

apply_io_sched() {
  _rc=0
  for _b in $(detect_storage_blocks); do
    _q="/sys/block/$_b/queue"
    _auto=1
    if [ "$PROFILE" != "stock" ] && [ "$IO_SCHED" != "auto" ]; then _auto=0; fi
    if [ "$_auto" = "1" ]; then _want="$(list_get "$STK_SCHEDS" "$_b")"; else _want="$IO_SCHED"; fi
    [ -n "$_want" ] || continue
    _avail="$(read_node "$_q/scheduler")"
    if [ "$(extract_bracketed "$_avail")" != "$_want" ]; then
      has_token "$_avail" "$_want" && write_node "$_q/scheduler" "$_want"
      if [ "$(extract_bracketed "$(read_node "$_q/scheduler")")" != "$_want" ]; then _rc=1; continue; fi
      # Đổi bộ lập lịch làm kernel đặt lại độ dài hàng đợi, nên trả về mức gốc
      [ "$_auto" = "1" ] && set_node "$_q/nr_requests" "$(list_get "$STK_DEPTHS" "$_b")"
    fi
  done
  [ "$_rc" = "0" ] || add_failed "I/O scheduler"
  return "$_rc"
}

read_cached_limit() {
  dumpsys activity settings 2>/dev/null | while IFS='=' read -r _k _v; do
    case "$_k" in
      *CUR_MAX_CACHED_PROCESSES) out "$_v"; break ;;
    esac
  done
}

# Android nhận thay đổi hơi trễ, nên đọc lại vài lần trước khi kết luận
wait_cached_limit() {
  for _i in 1 2 3; do
    [ "$(read_cached_limit)" = "$1" ] && return 0
    sleep 1
  done
  return 1
}

# Chỉ nâng, không bao giờ hạ thấp hơn mức của máy. Lệnh put bị máy chủ Google ghi đè mất,
# override thì giữ được; máy không có override thì dùng put.
apply_cached_limit() {
  if [ -n "$CACHED_SET" ] && [ "$CACHED_SET" != "$P_MAX_CACHED" ]; then
    cmd device_config clear_override activity_manager max_cached_processes >/dev/null 2>&1
    cmd device_config delete activity_manager max_cached_processes >/dev/null 2>&1
    CACHED_SET=""
    [ -n "$P_MAX_CACHED" ] && sleep 1
  fi
  [ -n "$P_MAX_CACHED" ] || return 0
  _lim="$(read_cached_limit)"
  case "$_lim" in ''|*[!0-9]*) return 0 ;; esac
  [ "$_lim" -ge "$P_MAX_CACHED" ] && return 0
  cmd device_config override activity_manager max_cached_processes "$P_MAX_CACHED" >/dev/null 2>&1 || \
    cmd device_config put activity_manager max_cached_processes "$P_MAX_CACHED" >/dev/null 2>&1
  CACHED_SET="$P_MAX_CACHED"
  wait_cached_limit "$P_MAX_CACHED" && return 0
  add_failed "max_cached_processes"
  return 1
}

# Android bỏ qua việc đếm và giết tiến trình con khi cài đặt này là false.
# Chỉ hoàn trả khi chính module đã đổi, để không xóa giá trị người dùng tự đặt.
apply_phantom() {
  _pk="settings_enable_monitor_phantom_procs"
  _pv="$(settings get global $_pk 2>/dev/null)"
  if [ "$PHANTOM_FIX" = "1" ] && [ "$PROFILE" != "stock" ]; then
    # Đã tắt sẵn (người dùng tự đặt, hoặc module đặt từ trước): không cần làm gì
    [ "$_pv" = "false" ] && return 0
    [ "$PHANTOM_SET" = "1" ] || PHANTOM_PREV="$_pv"
    PHANTOM_SET=1
    settings put global $_pk false >/dev/null 2>&1
    [ "$(settings get global $_pk 2>/dev/null)" = "false" ] && return 0
    add_failed "phantom"
    return 1
  fi
  [ "$PHANTOM_SET" = "1" ] || return 0
  case "$PHANTOM_PREV" in
    ''|null) settings delete global $_pk >/dev/null 2>&1 ;;
    *) settings put global $_pk "$PHANTOM_PREV" >/dev/null 2>&1 ;;
  esac
  PHANTOM_SET=""; PHANTOM_PREV=""
}

# Cờ do bản ≤ 2.6.3 đặt: CacheOomRanker không được Android 16 dùng tới, giới hạn tiến trình con thì thừa
clean_old_flags() {
  [ "$DC_CLEAN" = "1" ] && return 0
  for _f in use_oom_re_ranking max_phantom_processes max_cached_processes; do
    cmd device_config delete activity_manager "$_f" >/dev/null 2>&1
  done
  # Bản cũ tắt giám sát tiến trình con mà không ghi lại; ghi nhận để sau này hoàn trả được
  if [ "$PHANTOM_FIX" = "1" ] && [ -z "$PHANTOM_SET" ] && \
     [ "$(settings get global settings_enable_monitor_phantom_procs 2>/dev/null)" = "false" ]; then PHANTOM_SET=1; fi
  DC_CLEAN=1
  # Android cập nhật giới hạn app nền hơi trễ, chờ để lần đọc sau ra đúng mức gốc
  sleep 1
}

# Đợt gom F2FS trước bị ngắt giữa chừng thì tắt chế độ gom gấp, tránh chạy mãi
recover_gc() {
  [ -f "$GC_MARK" ] || return 0
  _gb=""; _gp=""; _gd=""; _gs=""
  read -r _gb _gp _gd _gs < "$GC_MARK"
  if [ "$_gb" = "$(current_boot)" ] && [ -n "$_gd" ]; then
    # Vẫn đang gom thật (đúng tiến trình của module, không phải số tiến trình được cấp lại)
    case "$(cat "/proc/$_gp/cmdline" 2>/dev/null | tr '\0' ' ')" in *ramopt*) return 0 ;; esac
    write_node "/sys/fs/f2fs/$_gd/gc_urgent" 0
    [ -n "$_gs" ] && write_node "/sys/fs/f2fs/$_gd/gc_urgent_sleep_time" "$_gs"
    log_msg "Stopped a leftover F2FS cleanup."
  fi
  rm -f "$GC_MARK"
}

# Kernel vivo đếm số lần luồng quan trọng (gồm giao diện) phải chờ cấp RAM
read_stalls() {
  S_16=""; S_33=""
  [ -r "$STALL_NODE" ] || return 1
  while IFS=': ' read -r _k _v _; do
    case "$_k" in
      highqos_allocstall_ge_16ms) S_16="$_v" ;;
      highqos_allocstall_ge_33ms) S_33="$_v" ;;
    esac
  done < "$STALL_NODE"
}

# Bắt đầu đếm lại khi đổi chế độ, để thấy được chế độ đang dùng có ít khựng hơn không
mark_stalls() {
  _key="$MOD_VER/$PROFILE/$MGLRU/$ZRAM_CUSTOM"
  _boot="$(current_boot)"
  if [ "$ST_KEY" = "$_key" ] && [ "$ST_BOOT" = "$_boot" ]; then return 0; fi
  read_stalls || return 0
  ST_KEY="$_key"; ST_BOOT="$_boot"; ST_UP="$(uptime_s)"; ST_16="$S_16"; ST_33="$S_33"
}

# Phần kernel: chạy được cả khi Android chưa lên
apply_kernel() {
  recover_gc
  restore_legacy
  load_profile_params
  apply_vm
  apply_swappiness
  apply_mglru
  apply_io_sched
}

# Phần cài đặt Android: cần system_server
apply_android() {
  clean_old_flags
  apply_cached_limit
  apply_phantom
}

# Dùng khi gỡ module (uninstall.sh): trả thông số kernel về gốc, không gọi tới Android
cmd_restore_kernel() {
  load_config
  cmd_snapshot
  load_snapshot
  PROFILE="stock"
  apply_kernel
}

cmd_apply() {
  load_config
  load_state
  _silent=0
  if [ "$1" = "--silent" ]; then
    _silent=1
  elif [ -n "$1" ]; then
    case "$1" in
      balanced|multitask|gaming|stock)
        PROFILE="$1"
        save_config
        ;;
      *)
        echo "ERROR=$(t "Chế độ không hợp lệ: $1" "Invalid profile: $1" "无效模式：$1" "Неверный профиль: $1")"
        return 1
        ;;
    esac
  fi

  cmd_snapshot
  load_snapshot
  FAILED=""
  # Ghi dấu trước khi đổi: nếu bị ngắt giữa chừng thì lần sau vẫn biết kernel không còn ở giá trị gốc
  APPLIED_BOOT="$(current_boot)"
  save_state

  apply_kernel
  apply_android

  mark_stalls
  LAST_APPLY_TIME="$(now_str)"
  save_state

  if [ "$PROFILE" = "stock" ] && [ -z "$STK_WM_SCALE$STK_VFS_CACHE" ]; then
    log_msg "Stock values are not known in this boot; a full reboot restores them."
    [ "$_silent" = "0" ] && echo "WARN=$(t 'Không có bản lưu thông số gốc. Khởi động lại hẳn máy là mọi thông số về gốc.' 'No saved stock values. A full reboot brings every value back to stock.' '没有已保存的默认参数，完整重启后即可恢复默认。' 'Нет сохранённых заводских значений. Полная перезагрузка вернёт их.')"
    return 0
  fi

  _detail="wm_scale=${P_WMSCALE:-?}, min_free=${P_MINFREE:-?}, swappiness=${P_SWAP:-${STK_APPS_SWAP:-$STK_SWAPPINESS}}, MGLRU=$MGLRU, sched=$IO_SCHED"
  if [ -n "$FAILED" ]; then
    log_msg "Applied profile=$PROFILE ($_detail). Not accepted by the system: $FAILED."
    [ "$_silent" = "0" ] && echo "WARN=$(t "Đã áp dụng, nhưng hệ thống không nhận: $FAILED." "Applied, but the system did not accept: $FAILED." "已应用，但系统未接受：$FAILED。" "Применено, но система не приняла: $FAILED.")"
    return 0
  fi
  if [ "$_silent" = "0" ]; then
    log_msg "Applied profile=$PROFILE ($_detail)."
    if [ "$PROFILE" = "stock" ]; then
      echo "OK=$(t 'Đã trả RAM và bộ nhớ về thông số gốc của máy.' 'RAM and storage are back to the stock values of this device.' '内存与存储参数已恢复为系统默认。' 'Параметры ОЗУ и накопителя возвращены к заводским.')"
    else
      echo "OK=$(t "Đã áp dụng chế độ $(prof_name)." "Applied: $(prof_name)." "已应用：$(prof_name)。" "Применено: $(prof_name).")"
    fi
  fi
  return 0
}

prof_name() {
  case "$PROFILE" in
    multitask) t 'Đa nhiệm' 'Multitask' '多任务' 'Многозадачность' ;;
    gaming) t 'Gaming' 'Gaming' '游戏' 'Игры' ;;
    stock) t 'Mặc định gốc' 'Stock' '系统默认' 'Сток' ;;
    *) t 'Cân bằng' 'Balanced' '均衡' 'Баланс' ;;
  esac
}

# =========================================================
# 4. ĐỔI TỪNG TÙY CHỌN (CHỈ ÁP DỤNG ĐÚNG PHẦN VỪA ĐỔI)
# =========================================================
cmd_set_config() {
  load_config
  load_state
  # Tên biến riêng: _k/_v bị load_config, read_meminfo dùng lại
  _ckey="$1"
  _cval="$2"
  _reapply=1
  _bad="$(t 'Giá trị không hợp lệ' 'Invalid value' '无效的值' 'Неверное значение')"

  case "$_ckey" in
    LANG_UI)
      case "$_cval" in auto|vi|en|zh|ru) LANG_UI="$_cval"; UI_L="$(eff_lang)"; _reapply=0 ;; *) echo "ERROR=$_bad: $_ckey"; return 1 ;; esac ;;
    MGLRU)
      case "$_cval" in auto|0|1) MGLRU="$_cval" ;; *) echo "ERROR=$_bad: $_ckey"; return 1 ;; esac ;;
    PHANTOM_FIX)
      case "$_cval" in 0|1) PHANTOM_FIX="$_cval" ;; *) echo "ERROR=$_bad: $_ckey"; return 1 ;; esac ;;
    IO_SCHED)
      case "$_cval" in auto|vkyber|kyber|mq-deadline|bfq|none) IO_SCHED="$_cval" ;; *) echo "ERROR=$_bad: $_ckey"; return 1 ;; esac ;;
    ZRAM_CUSTOM)
      case "$_cval" in 0|1) ZRAM_CUSTOM="$_cval"; _reapply=0 ;; *) echo "ERROR=$_bad: $_ckey"; return 1 ;; esac ;;
    ZRAM_SIZE_GB)
      case "$_cval" in 4|6|8|10|12|16) ZRAM_SIZE_GB="$_cval"; _reapply=0 ;; *) echo "ERROR=$_bad: $_ckey"; return 1 ;; esac ;;
    ZRAM_ALGO)
      case "$_cval" in lz4|zstd|lzo-rle|lzo) ZRAM_ALGO="$_cval"; _reapply=0 ;; *) echo "ERROR=$_bad: $_ckey"; return 1 ;; esac ;;
    *)
      echo "ERROR=$(t "Không có tùy chọn này: $_ckey" "No such option: $_ckey" "没有此选项：$_ckey" "Нет такой опции: $_ckey")"
      return 1
      ;;
  esac

  cmd_snapshot
  load_snapshot
  # Chọn trùng với máy gốc thì lưu là "theo máy", để bản cập nhật hệ thống đổi mặc định cũng theo được
  if [ "$_ckey" = "MGLRU" ] && [ "$MGLRU" != "auto" ] && [ -n "$STK_MGLRU_EN" ]; then
    _sm=0; mglru_is_on "$STK_MGLRU_EN" && _sm=1
    [ "$_sm" = "$MGLRU" ] && MGLRU="auto"
  fi
  save_config

  _on="$(t 'Đã bật' 'Enabled' '已开启' 'Включено')"
  _off="$(t 'Đã tắt' 'Disabled' '已关闭' 'Выключено')"
  _st="$_off"; [ "$_cval" = "1" ] && _st="$_on"
  case "$_ckey" in
    MGLRU)
      if [ "$_cval" = "auto" ]; then _label="MGLRU: $(t 'theo máy gốc' 'device default' '系统默认' 'как в системе')"
      else _label="$_st MGLRU"; fi ;;
    PHANTOM_FIX) _label="$_st $(t 'chống kill tiến trình nền' 'phantom process protection' '后台子进程保护' 'защита фоновых процессов')" ;;
    IO_SCHED)
      if [ "$_cval" = "auto" ]; then _label="I/O Scheduler: $(t 'theo máy gốc' 'device default' '系统默认' 'как в системе')"
      else _label="I/O Scheduler: $_cval"; fi ;;
    ZRAM_CUSTOM)
      if [ "$_cval" = "1" ]; then
        _label="$_on $(t 'ghi đè ZRAM. Chọn dung lượng rồi bấm Áp dụng.' 'ZRAM override. Pick a size, then tap Apply.' 'ZRAM 覆盖。选择容量后点击应用。' 'переопределение ZRAM. Выберите размер и нажмите «Применить».')"
      else
        _label="$_off $(t 'ghi đè ZRAM. ZRAM gốc trở lại sau khi khởi động lại hẳn máy.' 'ZRAM override. Stock ZRAM returns after a full reboot.' 'ZRAM 覆盖。完整重启后恢复系统 ZRAM。' 'переопределение ZRAM. Заводской ZRAM вернётся после полной перезагрузки.')"
      fi ;;
    *)           _label="$_ckey = $_cval" ;;
  esac

  if [ "$_reapply" = "0" ]; then
    log_msg "Saved $_ckey=$_cval"
    echo "OK=$_label"
    return 0
  fi

  if [ "$PROFILE" = "stock" ]; then
    log_msg "Saved $_ckey=$_cval (profile=stock, not applied)"
    echo "WARN=$(t 'Đã lưu. Tùy chọn này chỉ có tác dụng khi bạn chọn chế độ khác Mặc định gốc.' 'Saved. This option only takes effect in a profile other than Stock.' '已保存。该选项仅在非“系统默认”模式下生效。' 'Сохранено. Опция действует только в режиме, отличном от заводского.')"
    return 0
  fi

  FAILED=""
  APPLIED_BOOT="$(current_boot)"
  save_state
  case "$_ckey" in
    MGLRU)       apply_mglru ;;
    PHANTOM_FIX) apply_phantom ;;
    IO_SCHED)    apply_io_sched ;;
  esac
  mark_stalls
  if [ -z "$FAILED" ]; then
    LAST_APPLY_TIME="$(now_str)"
    save_state
    log_msg "Set $_ckey=$_cval"
    echo "OK=$_label"
  else
    save_state
    log_msg "Set $_ckey=$_cval: saved but the system did not accept it"
    echo "WARN=$(t 'Đã lưu nhưng hệ thống không nhận thay đổi này' 'Saved, but the system did not accept this change' '已保存，但系统未接受此更改' 'Сохранено, но система не приняла изменение') ($_ckey)."
  fi
}

# =========================================================
# 5. CẤU HÌNH ZRAM RIÊNG (CHỈ CHẠY KHI NGƯỜI DÙNG BẬT)
# =========================================================
zram_swap_on() {
  while read -r _dev _rest; do
    case "$_dev" in */zram0) return 0 ;; esac
  done < /proc/swaps
  return 1
}

zram_swap_prio() {
  while read -r _dev _type _size _used _prio _rest; do
    case "$_dev" in */zram0) out "$_prio"; return 0 ;; esac
  done < /proc/swaps
}

# Dựng lại zram0: số byte, thuật toán, thuật toán phụ, độ ưu tiên swap.
# Chỉ trả về 0 khi /proc/swaps cho thấy swap đã chạy lại thật.
zram_build() {
  write_node "$ZRAM/reset" 1 || return 1
  write_node "$ZRAM/comp_algorithm" "$2"
  [ "$(extract_bracketed "$(read_node "$ZRAM/comp_algorithm")")" = "$2" ] || return 1
  if [ -n "$3" ] && [ "$3" != "$2" ] && [ -e "$ZRAM/recomp_algorithm" ]; then
    write_node "$ZRAM/recomp_algorithm" "algo=$3 priority=1"
  fi
  write_node "$ZRAM/disksize" "$1" || return 1
  [ "$(read_node "$ZRAM/disksize")" = "$1" ] || return 1
  mkswap /dev/block/zram0 >/dev/null 2>&1 || return 1
  swapon -p "${4:-32758}" /dev/block/zram0 2>/dev/null || swapon /dev/block/zram0 2>/dev/null || return 1
  zram_swap_on
}

cmd_apply_zram() {
  load_config
  _mode="$1"

  if [ "$ZRAM_CUSTOM" != "1" ]; then
    [ "$_mode" = "manual" ] && echo "OK=$(t 'Đang giữ ZRAM gốc của máy, không đổi gì.' 'Keeping the stock ZRAM, nothing changed.' '保持系统默认 ZRAM，未做更改。' 'Используется заводской ZRAM, ничего не изменено.')"
    return 0
  fi

  if [ ! -d "$ZRAM" ]; then
    echo "ERROR=$(t 'Máy không có zram0.' 'This device has no zram0.' '设备没有 zram0。' 'На устройстве нет zram0.')"
    return 1
  fi

  _algos="$(read_node "$ZRAM/comp_algorithm")"
  if ! has_token "$_algos" "$ZRAM_ALGO"; then
    echo "ERROR=$(t "Kernel không có thuật toán $ZRAM_ALGO (có: $_algos)." "The kernel has no $ZRAM_ALGO algorithm (available: $_algos)." "内核不支持 $ZRAM_ALGO（可用：$_algos）。" "В ядре нет алгоритма $ZRAM_ALGO (есть: $_algos).")"
    return 1
  fi

  _target_bytes="$(gb_to_bytes "$ZRAM_SIZE_GB")"
  _cur_bytes="$(read_node "$ZRAM/disksize" || echo 0)"
  _cur_algo="$(extract_bracketed "$_algos")"
  _cur_recomp="$(extract_bracketed "$(read_node "$ZRAM/recomp_algorithm")")"
  _cur_prio="$(zram_swap_prio)"

  if [ "$_cur_bytes" = "$_target_bytes" ] && [ "$_cur_algo" = "$ZRAM_ALGO" ] && zram_swap_on; then
    [ "$_mode" = "manual" ] && echo "OK=$(t "ZRAM đã đúng ${ZRAM_SIZE_GB} GB ($ZRAM_ALGO)." "ZRAM is already ${ZRAM_SIZE_GB} GB ($ZRAM_ALGO)." "ZRAM 已是 ${ZRAM_SIZE_GB} GB（$ZRAM_ALGO）。" "ZRAM уже ${ZRAM_SIZE_GB} ГБ ($ZRAM_ALGO).")"
    return 0
  fi

  read_meminfo
  _need_kb=$((SWAP_USED_KB + 1048576))
  if [ "$SWAP_USED_KB" -gt 0 ] && [ "$MEM_AVAIL_KB" -lt "$_need_kb" ]; then
    _avmb=$((MEM_AVAIL_KB / 1024)); _swmb=$((SWAP_USED_KB / 1024))
    log_msg "Skipped live ZRAM change: ${_avmb} MB available, ${_swmb} MB in ZRAM."
    echo "WARN=$(t "RAM khả dụng (${_avmb} MB) chưa đủ để chuyển ${_swmb} MB ra khỏi ZRAM. Đã lưu, sẽ tự áp dụng khi máy khởi động lại." "Not enough available RAM (${_avmb} MB) to move ${_swmb} MB out of ZRAM. Saved; it will be applied at the next reboot." "可用内存（${_avmb} MB）不足以移出 ZRAM 中的 ${_swmb} MB。已保存，下次重启时应用。" "Доступной ОЗУ (${_avmb} МБ) мало, чтобы вынести ${_swmb} МБ из ZRAM. Сохранено, применится после перезагрузки.")"
    return 2
  fi

  _bd_cur="$(read_node "$ZRAM/backing_dev" || echo '')"
  _had_bd=0
  if [ -n "$_bd_cur" ] && [ "$_bd_cur" != "none" ]; then _had_bd=1; fi

  _had_zhp=0
  if [ -w "$ZRAM/zhp/zhpd_pause" ]; then
    write_node "$ZRAM/zhp/zhpd_pause" 1 && _had_zhp=1
  fi

  if zram_swap_on && ! swapoff /dev/block/zram0 2>/dev/null; then
    [ "$_had_zhp" = "1" ] && write_node "$ZRAM/zhp/zhpd_pause" 0
    log_msg "swapoff zram0 failed, ZRAM left as it was."
    echo "ERROR=$(t 'Không tắt được ZRAM hiện tại, chưa đổi gì. Hãy thử lại sau khi khởi động lại máy.' 'Could not switch off the current ZRAM, nothing changed. Try again after a reboot.' '无法关闭当前 ZRAM，未做更改。请重启后重试。' 'Не удалось отключить текущий ZRAM, ничего не изменено. Повторите после перезагрузки.')"
    return 1
  fi

  # Giữ thuật toán nén phụ của máy, không có thì dùng zstd. Đã nén chính bằng zstd thì không cần nén phụ.
  _recomp="${_cur_recomp:-zstd}"
  [ "$ZRAM_ALGO" = "zstd" ] && _recomp=""

  _ok=0
  zram_build "$_target_bytes" "$ZRAM_ALGO" "$_recomp" "$_cur_prio" && _ok=1
  _back=0
  if [ "$_ok" = "0" ]; then
    # Không dựng được cấu hình mới: dựng lại như cũ, không để máy chạy mà không có ZRAM
    swapoff /dev/block/zram0 2>/dev/null
    zram_build "$_cur_bytes" "$_cur_algo" "$_cur_recomp" "$_cur_prio" && _back=1
  fi
  [ "$_had_zhp" = "1" ] && write_node "$ZRAM/zhp/zhpd_pause" 0

  if [ "$_ok" = "0" ]; then
    if [ "$_back" = "1" ]; then
      log_msg "ZRAM ${ZRAM_SIZE_GB} GB ($ZRAM_ALGO) failed, went back to $_cur_algo with the previous size."
      echo "ERROR=$(t 'Không dựng được ZRAM mới, đã dựng lại như cũ.' 'The new ZRAM could not be set up; the previous one is back.' '无法创建新的 ZRAM，已恢复原配置。' 'Новый ZRAM не создан, возвращён прежний.')"
    else
      log_msg "ZRAM setup failed and the previous one could not be restored: the device has no ZRAM until reboot."
      echo "ERROR=$(t 'Không dựng được ZRAM. Máy đang chạy không có ZRAM, hãy khởi động lại máy.' 'ZRAM could not be set up. The device is running without ZRAM; please reboot.' 'ZRAM 创建失败，设备当前没有 ZRAM，请重启。' 'ZRAM не создан. Устройство работает без ZRAM, перезагрузите его.')"
    fi
    return 1
  fi

  log_msg "Applied custom ZRAM: ${ZRAM_SIZE_GB} GB ($ZRAM_ALGO), detached backing_dev=${_bd_cur:-none}."
  if [ "$_had_bd" = "1" ]; then
    echo "OK=$(t "ZRAM giờ là ${ZRAM_SIZE_GB} GB ($ZRAM_ALGO), chỉ nằm trong RAM. File đệm UFS của RAM mở rộng đã ngắt." "ZRAM is now ${ZRAM_SIZE_GB} GB ($ZRAM_ALGO), in RAM only. The UFS file of Extended RAM is detached." "ZRAM 现为 ${ZRAM_SIZE_GB} GB（$ZRAM_ALGO），仅在内存中。内存融合的 UFS 文件已断开。" "ZRAM теперь ${ZRAM_SIZE_GB} ГБ ($ZRAM_ALGO), только в ОЗУ. Файл UFS Расширения ОЗУ отключён.")"
  else
    echo "OK=$(t "ZRAM giờ là ${ZRAM_SIZE_GB} GB ($ZRAM_ALGO)." "ZRAM is now ${ZRAM_SIZE_GB} GB ($ZRAM_ALGO)." "ZRAM 现为 ${ZRAM_SIZE_GB} GB（$ZRAM_ALGO）。" "ZRAM теперь ${ZRAM_SIZE_GB} ГБ ($ZRAM_ALGO).")"
  fi
  return 0
}

# =========================================================
# 6. THU GỌN ZRAM
# Không xóa cache trang (drop_caches) và không ép dồn bộ nhớ (compact_memory): cả hai làm máy chậm hơn.
# =========================================================
cmd_boost_ram() {
  load_config
  read_meminfo
  read_zram_mm
  _avail_before="$MEM_AVAIL_KB"
  _zram_before="$(bytes_to_kb "$ZRAM_MEM_USED_BYTES")"

  if [ -w "$ZRAM/recompress" ] && [ -n "$(read_node "$ZRAM/recomp_algorithm")" ]; then
    write_node "$ZRAM/recompress" "type=huge"
  fi
  [ -w "$ZRAM/compact" ] && write_node "$ZRAM/compact" 1

  sleep 1
  read_meminfo
  read_zram_mm
  _saved_mb=$(( (_zram_before - $(bytes_to_kb "$ZRAM_MEM_USED_BYTES")) / 1024 ))
  [ "$_saved_mb" -lt 0 ] && _saved_mb=0
  _curmb=$((MEM_AVAIL_KB / 1024))
  log_msg "Compacted ZRAM: ${_saved_mb} MB, available RAM $((_avail_before / 1024)) -> ${_curmb} MB."
  echo "OK=$(t "Đã thu gọn ZRAM được ${_saved_mb} MB. RAM khả dụng: ${_curmb} MB." "ZRAM compacted by ${_saved_mb} MB. Available RAM: ${_curmb} MB." "ZRAM 已缩减 ${_saved_mb} MB。可用内存：${_curmb} MB。" "ZRAM уплотнён на ${_saved_mb} МБ. Доступно ОЗУ: ${_curmb} МБ.")"
}

# =========================================================
# 7. DỌN CACHE APP & LOG LỖI CŨ
# auto = gọi từ nút tối ưu nhanh: chỉ đụng tới cache app khi /data còn trống dưới 10%,
# vì xóa cache lúc còn nhiều chỗ chỉ làm app phải tải lại.
# =========================================================
cmd_clean_cache() {
  load_config
  _auto=0; [ "$1" = "auto" ] && _auto=1
  _mnt="$(detect_data_mount)"
  set -- $(get_fs_kb "$_mnt")
  _tot_kb="$1"; _avail_before="$3"
  _low=0
  [ "$_tot_kb" -gt 0 ] && [ "$_avail_before" -lt $((_tot_kb / 10)) ] && _low=1

  # Log lỗi cũ hơn 1 ngày. Log mới giữ lại để còn tra lỗi.
  _log_files=0
  for _ldir in /data/tombstones /data/anr /data/system/dropbox /data/vendor/tombstones; do
    [ -d "$_ldir" ] || continue
    _n="$(find "$_ldir" -maxdepth 1 -type f -mtime +1 -print -delete 2>/dev/null | wc -l | tr -d ' ')"
    _log_files=$((_log_files + ${_n:-0}))
  done

  _cache_files=0
  if [ "$_auto" = "0" ] || [ "$_low" = "1" ]; then
    _ext_base=""
    if [ -d /data/media/0/Android/data ]; then
      _ext_base="/data/media/0/Android/data"
    elif [ -d /sdcard/Android/data ]; then
      _ext_base="/sdcard/Android/data"
    fi
    if [ -n "$_ext_base" ]; then
      for _cdir in "$_ext_base"/*/cache; do
        [ -d "$_cdir" ] && [ ! -L "$_cdir" ] || continue
        # Chỉ xóa file cũ hơn 1 ngày, giữ nguyên thư mục: file app đang dùng dở không bị mất
        _n="$(find "$_cdir" -type f -mtime +1 -print -delete 2>/dev/null | wc -l | tr -d ' ')"
        _cache_files=$((_cache_files + ${_n:-0}))
      done
    fi
  fi
  # Sắp hết chỗ: nhờ Android tự xóa bớt cache app, vừa đủ để còn trống 15%
  if [ "$_low" = "1" ] && command -v pm >/dev/null 2>&1; then
    pm trim-caches "$((_tot_kb / 100 * 15))K" >/dev/null 2>&1
  fi

  sync
  sleep 1
  set -- $(get_fs_kb "$_mnt")
  _freed_mb=$((($3 - _avail_before) / 1024))
  [ "$_freed_mb" -lt 0 ] && _freed_mb=0
  _free_gb=$(($3 / 1048576))

  load_state
  LAST_CLEAN_TIME="$(now_str)"
  save_state
  log_msg "Cleaned: ~${_freed_mb} MB, ${_cache_files} old app cache files, ${_log_files} old crash logs (low_space=$_low)."
  if [ "$_auto" = "1" ] && [ "$_low" = "0" ]; then
    echo "OK=$(t "Đã xóa ${_log_files} log lỗi cũ. Bộ nhớ còn trống ${_free_gb} GB nên giữ nguyên cache app." "Deleted ${_log_files} old crash logs. ${_free_gb} GB is free, so app caches were kept." "已删除 ${_log_files} 个旧崩溃日志。剩余 ${_free_gb} GB，保留应用缓存。" "Удалено старых краш-логов: ${_log_files}. Свободно ${_free_gb} ГБ, кэш приложений сохранён.")"
  elif [ "$_cache_files$_log_files" = "00" ] && [ "$_low" = "0" ]; then
    echo "OK=$(t "Không có cache app hay log lỗi nào cũ hơn 1 ngày để dọn." "No app cache files or crash logs older than 1 day to clean." "没有超过 1 天的应用缓存或崩溃日志可清理。" "Нет кэша приложений и краш-логов старше 1 дня.")"
  else
    echo "OK=$(t "Đã dọn khoảng ${_freed_mb} MB: ${_cache_files} file cache app và ${_log_files} log lỗi, đều cũ hơn 1 ngày." "Freed about ${_freed_mb} MB: ${_cache_files} app cache files and ${_log_files} crash logs, all older than 1 day." "已释放约 ${_freed_mb} MB：${_cache_files} 个应用缓存文件、${_log_files} 个崩溃日志（均早于 1 天）。" "Освобождено около ${_freed_mb} МБ: файлов кэша ${_cache_files}, краш-логов ${_log_files}, все старше 1 дня.")"
  fi
}

# =========================================================
# 8. TRIM & GOM PHÂN MẢNH F2FS
# Tham số: số giây gom tối đa. Dừng sớm khi không gom thêm được. Luôn trả gc_urgent về 0.
# =========================================================
cmd_trim_f2fs() {
  load_config
  _gc_max="$1"
  case "$_gc_max" in ''|*[!0-9]*) _gc_max=45 ;; esac
  recover_gc
  _f2fs="$(detect_f2fs_dev)"
  _fd="/sys/fs/f2fs/$_f2fs"

  _gc_ran=0; _dirty_before=0; _free_before=0; _dirty_after=0; _free_after=0
  if [ -n "$_f2fs" ] && [ -w "$_fd/gc_urgent" ] && [ ! -f "$GC_MARK" ]; then
    _dirty_before="$(read_node "$_fd/dirty_segments" || echo 0)"
    _free_before="$(read_node "$_fd/free_segments" || echo 0)"
    _orig_sleep="$(read_node "$_fd/gc_urgent_sleep_time")"
    _stop_gc() {
      write_node "$_fd/gc_urgent" 0
      [ -n "$_orig_sleep" ] && write_node "$_fd/gc_urgent_sleep_time" "$_orig_sleep"
      rm -f "$GC_MARK"
    }
    trap '_stop_gc; exit 130' INT TERM HUP
    ensure_dirs
    echo "$(current_boot) $$ $_f2fs $_orig_sleep" > "$GC_MARK"
    write_node "$_fd/gc_urgent_sleep_time" 50
    write_node "$_fd/gc_urgent" 1 && _gc_ran=1
    # Tiến độ = số đoạn trống tăng hoặc số đoạn dở dang giảm
    _t=0; _still=0; _prev=$((_free_before - _dirty_before))
    while [ "$_t" -lt "$_gc_max" ]; do
      sleep 3
      _t=$((_t + 3))
      _now=$(( $(read_node "$_fd/free_segments" || echo 0) - $(read_node "$_fd/dirty_segments" || echo 0) ))
      if [ "$_now" -gt "$_prev" ]; then _still=0; else _still=$((_still + 1)); fi
      [ "$_still" -ge 4 ] && break
      _prev="$_now"
    done
    _stop_gc
    trap - INT TERM HUP
    # Đoạn vừa gom chỉ được tính là trống sau khi F2FS ghi điểm kiểm tra
    sync
    _dirty_after="$(read_node "$_fd/dirty_segments" || echo 0)"
    _free_after="$(read_node "$_fd/free_segments" || echo 0)"
  fi

  # sm fstrim chỉ gửi yêu cầu, hệ thống TRIM ngầm; vì vậy không báo là đã xong
  _trim=0
  if command -v sm >/dev/null 2>&1 && sm fstrim >/dev/null 2>&1; then
    _trim=1
  elif command -v fstrim >/dev/null 2>&1 && fstrim /data >/dev/null 2>&1; then
    _trim=1
  fi

  _gain_mb=$(( (_free_after - _free_before) * 2 ))
  [ "$_gain_mb" -lt 0 ] && _gain_mb=0
  # Đọc lại trạng thái ngay trước khi ghi: trong lúc gom có thể chế độ đã được đổi
  load_state
  LAST_TRIM_TIME="$(now_str)"
  save_state
  log_msg "F2FS GC ($_f2fs, ran=$_gc_ran, ${_t:-0}s): dirty $_dirty_before->$_dirty_after, free $_free_before->$_free_after. TRIM requested=$_trim."
  if [ "$_gc_ran" = "0" ] && [ "$_trim" = "0" ]; then
    echo "WARN=$(t 'Máy không cho gom F2FS và không nhận lệnh TRIM.' 'This device allows neither F2FS cleanup nor TRIM.' '设备不支持 F2FS 整理，也不接受 TRIM。' 'Устройство не поддерживает ни сборку F2FS, ни TRIM.')"
    return 0
  fi
  if [ "$_gc_ran" = "1" ] && [ "$_gain_mb" = "0" ]; then
    _m1="$(t "F2FS chưa gom thêm được gì trong ${_t} giây." "F2FS had nothing more to gather in ${_t} s." "${_t} 秒内 F2FS 没有可整理的空间。" "За ${_t} с F2FS больше ничего не собрала.")"
  elif [ "$_gc_ran" = "1" ]; then
    _m1="$(t "Đã gom thêm ${_gain_mb} MB vùng trống liền trong ${_t} giây." "Gathered ${_gain_mb} MB of contiguous free space in ${_t} s." "${_t} 秒内整理出 ${_gain_mb} MB 连续空闲空间。" "За ${_t} с собрано ${_gain_mb} МБ непрерывного места.")"
  else
    _m1="$(t 'Không gom được F2FS.' 'F2FS cleanup did not run.' '未执行 F2FS 整理。' 'Сборка F2FS не выполнена.')"
  fi
  if [ "$_trim" = "1" ]; then
    _m2="$(t 'Đã yêu cầu hệ thống TRIM, việc này chạy ngầm.' 'TRIM was requested and runs in the background.' '已请求 TRIM，将在后台运行。' 'Запрошен TRIM, он идёт в фоне.')"
  else
    _m2="$(t 'Hệ thống không nhận lệnh TRIM.' 'The system did not accept TRIM.' '系统未接受 TRIM。' 'Система не приняла TRIM.')"
  fi
  echo "OK=$_m1 $_m2"
}

# =========================================================
# 9. DỌN FILE BIÊN DỊCH ART THỪA
# =========================================================
cmd_art_cleanup() {
  load_config
  if command -v pm >/dev/null 2>&1 && pm art cleanup >/dev/null 2>&1; then
    log_msg "Ran pm art cleanup."
    echo "OK=$(t 'Đã xóa các file biên dịch ART không còn dùng.' 'Removed unused ART compilation files.' '已删除不再使用的 ART 编译文件。' 'Неиспользуемые файлы компиляции ART удалены.')"
    return 0
  fi
  echo "WARN=$(t "Android trên máy này không có lệnh 'pm art cleanup'." "Android on this device has no 'pm art cleanup'." "本机 Android 不支持 pm art cleanup。" "В этой версии Android нет 'pm art cleanup'.")"
}

# =========================================================
# 10. TỐI ƯU NHANH (NÚT ACTION & WEBUI)
# =========================================================
cmd_quick_all() {
  load_config
  echo "RAM & Storage Optimizer v${MOD_VER}"
  echo "$(t 'Chế độ' 'Profile' '模式' 'Профиль'): $(prof_name)"
  echo ""
  _r="$(cmd_apply)"
  echo "[1/4] ${_r#*=}"
  _r="$(cmd_boost_ram)"
  echo "[2/4] ${_r#*=}"
  _r="$(cmd_clean_cache auto)"
  echo "[3/4] ${_r#*=}"
  _r="$(cmd_trim_f2fs 9)"
  echo "[4/4] ${_r#*=}"
}

# =========================================================
# 11. XUẤT TRẠNG THÁI (KEY=VALUE CHO WEBUI)
# =========================================================
# Các mục đang khác với giá trị mà chế độ hiện tại cần (bị hệ thống hoặc module khác đổi lại)
find_drift() {
  _dr=""
  _chk() {
    [ -n "$2" ] && [ -e "$1" ] || return 0
    [ "$(read_node "$1")" = "$2" ] || _dr="${_dr:+$_dr, }${1##*/}"
  }
  _chk $VM/vfs_cache_pressure "$P_VFS"
  _chk $VM/dirty_ratio "$P_DIRTY"
  _chk $VM/dirty_background_ratio "$P_DIRTY_BG"
  _chk $VM/min_free_kbytes "$P_MINFREE"
  _chk $VM/watermark_scale_factor "$P_WMSCALE"
  if [ -e "$MEMCG/apps/memory.swappiness" ]; then
    [ -n "$STK_APPS_SWAP" ] && _chk $MEMCG/apps/memory.swappiness "${P_SWAP:-$STK_APPS_SWAP}"
  else
    _chk $VM/swappiness "${P_SWAP:-$STK_SWAPPINESS}"
  fi
  if [ -n "$STK_MGLRU_EN" ] && [ -e "$LRU/enabled" ]; then
    _w="$MGLRU"; [ "$PROFILE" = "stock" ] && _w="auto"
    if [ "$_w" = "auto" ]; then _w=0; mglru_is_on "$STK_MGLRU_EN" && _w=1; fi
    _n=0; mglru_is_on "$(read_node "$LRU/enabled")" && _n=1
    [ "$_n" = "$_w" ] || _dr="${_dr:+$_dr, }MGLRU"
  fi
  out "$_dr"
}

cmd_status() {
  _lite=0
  [ "$1" = "lite" ] && _lite=1
  load_config
  load_state
  recover_gc
  read_meminfo
  read_zram_mm
  detect_cpu_policies

  _model="$(getprop ro.product.model 2>/dev/null || echo 'Android')"
  _brand="$(getprop ro.product.brand 2>/dev/null || echo '')"
  _and_ver="$(getprop ro.build.version.release 2>/dev/null || echo '')"
  _soc="$(read_node /sys/devices/soc0/machine || getprop ro.soc.model 2>/dev/null || echo 'Snapdragon')"
  _kern="$(uname -r 2>/dev/null || echo 'unknown')"

  _zram_size="$(read_node /sys/block/zram0/disksize || echo 0)"
  _zram_algos="$(read_node /sys/block/zram0/comp_algorithm || echo '')"
  _zram_algo="$(extract_bracketed "$_zram_algos")"
  _zram_recomp="$(extract_bracketed "$(read_node /sys/block/zram0/recomp_algorithm || echo '')")"
  _zram_bd="$(read_node /sys/block/zram0/backing_dev || echo '')"
  _zram_zhp=""
  [ -r /sys/block/zram0/zhp/enable ] && _zram_zhp="$(read_node /sys/block/zram0/zhp/enable || echo '')"
  _zram_mcomp=""
  [ -r /sys/block/zram0/zram_mcomp/enable ] && _zram_mcomp="$(read_node /sys/block/zram0/zram_mcomp/enable || echo '')"
  _zram_wb_read_kb=0; _zram_wb_written_kb=0; _zram_wb_cur_kb=0
  if [ -r /sys/block/zram0/bd_stat ]; then
    set -- $(cat /sys/block/zram0/bd_stat 2>/dev/null)
    if [ "$#" -ge 3 ]; then
      _zram_wb_cur_kb=$((${1:-0} * 4))
      _zram_wb_read_kb=$((${2:-0} * 4))
      _zram_wb_written_kb=$((${3:-0} * 4))
    fi
  elif [ -r /sys/block/zram0/zram_wb/stat ]; then
    set -- $(cat /sys/block/zram0/zram_wb/stat 2>/dev/null)
    if [ "$#" -ge 27 ]; then
      shift 23
      _zram_wb_read_kb="${1:-0}"
      _zram_wb_written_kb="${2:-0}"
      _zram_wb_cur_kb="${4:-0}"
    fi
  fi

  _mglru_avail=0; _mglru_en="N/A"; _mglru_ttl="0"
  if [ -r /sys/kernel/mm/lru_gen/enabled ]; then
    _mglru_avail=1
    _mglru_en="$(read_node /sys/kernel/mm/lru_gen/enabled)"
    _mglru_ttl="$(read_node /sys/kernel/mm/lru_gen/min_ttl_ms || echo 0)"
  fi
  _mglru_stock=""
  _sm="$(snap_get STK_MGLRU_EN)"
  if [ -n "$_sm" ]; then
    if mglru_is_on "$_sm"; then _mglru_stock=1; else _mglru_stock=0; fi
  fi

  # swappiness mà app thật sự nhận
  _app_swap="$(read_node $MEMCG/apps/memory.swappiness || read_node $VM/swappiness)"

  _pgscan_k=0; _pgsteal_k=0; _pgscan_d=0; _pgsteal_d=0; _compact_stall=0
  while read -r _k _v; do
    case "$_k" in
      pgscan_kswapd) _pgscan_k="$_v" ;;
      pgsteal_kswapd) _pgsteal_k="$_v" ;;
      pgscan_direct) _pgscan_d="$_v" ;;
      pgsteal_direct) _pgsteal_d="$_v" ;;
      compact_stall) _compact_stall="$_v" ;;
    esac
  done < /proc/vmstat 2>/dev/null

  # Số lần luồng giao diện phải chờ cấp RAM, tính từ lúc áp dụng chế độ đang dùng
  _boot="$(current_boot)"
  _st_avail=0; _st_16=""; _st_33=""; _st_sec=""
  if read_stalls && [ -n "$ST_16" ] && [ "$ST_BOOT" = "$_boot" ]; then
    _st_avail=1
    _st_16=$((S_16 - ST_16)); _st_33=$((S_33 - ST_33))
    _st_sec=$(($(uptime_s) - ST_UP))
  fi
  _applied=0
  [ -n "$_boot" ] && [ "$APPLIED_BOOT" = "$_boot" ] && _applied=1
  _sys_lang="$UI_L"
  [ "$LANG_UI" = "auto" ] || _sys_lang="$(detect_sys_lang)"

  _mnt="$(detect_data_mount)"
  set -- $(get_fs_kb "$_mnt")
  _d_tot="$1"; _d_used="$2"; _d_avail="$3"; _d_pct="$4"

  _blks="$(detect_storage_blocks)"
  _fb="${_blks%% *}"
  _ufs_scheds=""; _ufs_sched=""; _ufs_ra=""; _ufs_nr=""
  if [ -n "$_fb" ]; then
    _ufs_scheds="$(read_node "/sys/block/$_fb/queue/scheduler")"
    _ufs_sched="$(extract_bracketed "$_ufs_scheds")"
    _ufs_ra="$(read_node "/sys/block/$_fb/queue/read_ahead_kb")"
    _ufs_nr="$(read_node "/sys/block/$_fb/queue/nr_requests")"
  fi

  _ufshc="$(detect_ufshc)"
  _wb_on=""; _wb_avail=""
  if [ -n "$_ufshc" ]; then
    _wb_on="$(read_node "$_ufshc/wb_on" || echo '')"
    _wb_avail="$(read_node "$_ufshc/ufswbp/available_buffer_size" || echo '')"
  fi

  _f2fs="$(detect_f2fs_dev)"
  _dm_ra=""
  _f2fs_dirty=0; _f2fs_free=0; _f2fs_valid=0; _f2fs_main=0; _f2fs_ratio=0
  _f2fs_gc_mode=""; _f2fs_discard=0
  if [ -n "$_f2fs" ]; then
    _dm_ra="$(read_node "/sys/block/$_f2fs/queue/read_ahead_kb" || echo '')"
    _fd="/sys/fs/f2fs/$_f2fs"
    _f2fs_dirty="$(read_node "$_fd/dirty_segments" || echo 0)"
    _f2fs_free="$(read_node "$_fd/free_segments" || echo 0)"
    _f2fs_gc_mode="$(read_node "$_fd/gc_mode" || echo '')"
    if [ -r "$_fd/status_lite" ]; then
      while IFS=': ' read -r _k _v _; do
        case "$_k" in
          Validsegs) _f2fs_valid="$_v" ;;
          MainAreaSegs) _f2fs_main="$_v" ;;
          valid_blocks_ratio) _f2fs_ratio="$_v" ;;
          discard_blocks) _f2fs_discard="$_v" ;;
        esac
      done < "$_fd/status_lite"
    fi
  fi

  # Giám sát Nhiệt độ & Trạng thái xung nhịp (chỉ đọc cảm biến, không can thiệp CPU/GPU)
  _gpu_cur="$(hz_to_mhz "$(read_node /sys/class/kgsl/kgsl-3d0/devfreq/cur_freq || echo 0)")"
  _gpu_max="$(hz_to_mhz "$(read_node /sys/class/kgsl/kgsl-3d0/devfreq/max_freq || echo 0)")"
  _gpu_avail="$(read_node /sys/class/kgsl/kgsl-3d0/devfreq/available_frequencies || echo '')"
  _gpu_hwmax=0
  for _gf in $_gpu_avail; do
    _gm="$(hz_to_mhz "$_gf")"
    [ "$_gm" -gt "$_gpu_hwmax" ] && _gpu_hwmax="$_gm"
  done
  _gpu_tlvl="$(read_node /sys/class/kgsl/kgsl-3d0/thermal_pwrlevel || echo '')"

  _bat_temp="$(read_node /sys/class/power_supply/battery/temp || echo 0)"
  _cpu_temp_max=0
  _shell_temp=0
  for _tz in /sys/class/thermal/thermal_zone*; do
    [ -r "$_tz/type" ] && [ -r "$_tz/temp" ] || continue
    raw_node "$_tz/type"; _tt="$_raw_v"
    case "$_tt" in
      cpuss-*|cpu-1-*)
        raw_node "$_tz/temp"; _tv="$_raw_v"
        case "$_tv" in ''|*[!0-9]*) continue ;; esac
        [ "$_tv" -gt "$_cpu_temp_max" ] && _cpu_temp_max="$_tv"
        ;;
      tz_shell|shell_back|skin-msm-therm)
        raw_node "$_tz/temp"; _tv="$_raw_v"
        case "$_tv" in ''|*[!0-9]*) continue ;; esac
        [ "$_tv" -gt "$_shell_temp" ] && _shell_temp="$_tv"
        ;;
    esac
  done
  _cpu_temp_c=$((_cpu_temp_max / 1000))
  _shell_temp_c10=$((_shell_temp / 100))

  _p3_max_khz="$( [ -n "$P_BIG" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_BIG/scaling_max_freq" || echo 0 )"
  _p3_hw_khz="$( [ -n "$P_BIG" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_BIG/cpuinfo_max_freq" || echo 0 )"
  _p7_max_khz="$( [ -n "$P_PRIME" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/scaling_max_freq" || echo 0 )"
  _p7_hw_khz="$( [ -n "$P_PRIME" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/cpuinfo_max_freq" || echo 0 )"
  _p3_max_mhz=$((_p3_max_khz / 1000)); _p3_hw_mhz=$((_p3_hw_khz / 1000))
  _p7_max_mhz=$((_p7_max_khz / 1000)); _p7_hw_mhz=$((_p7_hw_khz / 1000))

  # Bản lite (WebUI tự làm mới định kỳ) bỏ qua lệnh gọi system_server; WebUI giữ giá trị lần đọc đầy đủ trước
  if [ "$_lite" = "0" ]; then
    load_snapshot
    load_profile_params
    echo "DRIFT=$(find_drift)"
    echo "AM_MAX_CACHED=$(read_cached_limit)"
    if [ "$(settings get global settings_enable_monitor_phantom_procs 2>/dev/null)" = "false" ]; then
      echo "PHANTOM_OFF=1"
    else
      echo "PHANTOM_OFF=0"
    fi
  fi

  cat <<EOF
MOD_VER=$MOD_VER
DEVICE_BRAND=$_brand
DEVICE_MODEL=$_model
ANDROID_VER=$_and_ver
SOC_NAME=$_soc
KERNEL_VER=$_kern
MEM_TOTAL_KB=$MEM_TOTAL_KB
MEM_USED_KB=$MEM_USED_KB
MEM_AVAIL_KB=$MEM_AVAIL_KB
MEM_FREE_KB=$MEM_FREE_KB
MEM_CACHED_KB=$MEM_CACHED_KB
MEM_BUFFERS_KB=$MEM_BUFFERS_KB
MEM_SLAB_RECLAIM_KB=$MEM_SLAB_RECLAIM_KB
MEM_SLAB_UNRECLAIM_KB=$MEM_SLAB_UNRECLAIM_KB
MEM_VITAL_KB=$MEM_VITAL_KB
MEM_ANON_KB=$MEM_ANON_KB
MEM_DIRTY_KB=$MEM_DIRTY_KB
SWAP_TOTAL_KB=$SWAP_TOTAL_KB
SWAP_FREE_KB=$SWAP_FREE_KB
SWAP_USED_KB=$SWAP_USED_KB
ZRAM_DISKSIZE_BYTES=$_zram_size
ZRAM_ALGO=$_zram_algo
ZRAM_ALGOS_AVAIL=$_zram_algos
ZRAM_RECOMP_ALGO=$_zram_recomp
ZRAM_ORIG_BYTES=$ZRAM_ORIG_BYTES
ZRAM_COMPR_BYTES=$ZRAM_COMPR_BYTES
ZRAM_MEM_USED_BYTES=$ZRAM_MEM_USED_BYTES
ZRAM_HUGE_PAGES=$ZRAM_HUGE_PAGES
ZRAM_SAME_PAGES=$ZRAM_SAME_PAGES
ZRAM_RATIO_X100=$ZRAM_RATIO_X100
ZRAM_ZHP_ENABLED=$_zram_zhp
ZRAM_BACKING_DEV=$_zram_bd
ZRAM_WB_WRITTEN_KB=$_zram_wb_written_kb
ZRAM_WB_READ_KB=$_zram_wb_read_kb
ZRAM_WB_CUR_KB=$_zram_wb_cur_kb
ZRAM_MCOMP=$_zram_mcomp
MGLRU_AVAIL=$_mglru_avail
MGLRU_ENABLED=$_mglru_en
MGLRU_MIN_TTL_MS=$_mglru_ttl
MGLRU_STOCK=$_mglru_stock
APPLIED=$_applied
APP_SWAPPINESS=$_app_swap
STALL_AVAIL=$_st_avail
STALL_16=$_st_16
STALL_33=$_st_33
STALL_SEC=$_st_sec
VM_VFS_CACHE=$(read_node /proc/sys/vm/vfs_cache_pressure || echo '')
VM_DIRTY_RATIO=$(read_node /proc/sys/vm/dirty_ratio || echo '')
VM_DIRTY_BG_RATIO=$(read_node /proc/sys/vm/dirty_background_ratio || echo '')
VM_MIN_FREE_KB=$(read_node /proc/sys/vm/min_free_kbytes || echo '')
VM_WATERMARK_SCALE=$(read_node /proc/sys/vm/watermark_scale_factor || echo '')
VM_COMPACT_PROACT=$(read_node /proc/sys/vm/compaction_proactiveness || echo '')
VM_PAGE_CLUSTER=$(read_node /proc/sys/vm/page-cluster || echo '')
VM_PGSCAN_KSWAPD=$_pgscan_k
VM_PGSTEAL_KSWAPD=$_pgsteal_k
VM_PGSCAN_DIRECT=$_pgscan_d
VM_PGSTEAL_DIRECT=$_pgsteal_d
VM_COMPACT_STALL=$_compact_stall
DATA_TOTAL_KB=$_d_tot
DATA_USED_KB=$_d_used
DATA_AVAIL_KB=$_d_avail
DATA_USE_PCT=$_d_pct
UFS_BLK=$_fb
UFS_SCHED=$_ufs_sched
UFS_SCHEDS_AVAIL=$_ufs_scheds
UFS_RA_KB=$_ufs_ra
UFS_NR_REQ=$_ufs_nr
UFS_WB_ON=$_wb_on
UFS_WB_AVAIL_HEX=$_wb_avail
F2FS_DEV=$_f2fs
DM_DATA_RA_KB=$_dm_ra
F2FS_DIRTY_SEGS=$_f2fs_dirty
F2FS_FREE_SEGS=$_f2fs_free
F2FS_VALID_SEGS=$_f2fs_valid
F2FS_MAIN_SEGS=$_f2fs_main
F2FS_VALID_RATIO=$_f2fs_ratio
F2FS_DISCARD_BLOCKS=$_f2fs_discard
F2FS_GC_MODE=$_f2fs_gc_mode
GPU_CUR_MHZ=$_gpu_cur
GPU_MAX_MHZ=$_gpu_max
GPU_HWMAX_MHZ=$_gpu_hwmax
GPU_THERM_LVL=$_gpu_tlvl
THERM_BAT_C10=$_bat_temp
THERM_CPU_C=$_cpu_temp_c
THERM_SHELL_C10=$_shell_temp_c10
CPU_P3_MAX_MHZ=$_p3_max_mhz
CPU_P3_HWMAX_MHZ=$_p3_hw_mhz
CPU_P7_MAX_MHZ=$_p7_max_mhz
CPU_P7_HWMAX_MHZ=$_p7_hw_mhz
CFG_PROFILE=$PROFILE
CFG_LANG_UI=$LANG_UI
SYS_LANG=$_sys_lang
CFG_MGLRU=$MGLRU
CFG_PHANTOM_FIX=$PHANTOM_FIX
CFG_IO_SCHED=$IO_SCHED
CFG_ZRAM_CUSTOM=$ZRAM_CUSTOM
CFG_ZRAM_SIZE_GB=$ZRAM_SIZE_GB
CFG_ZRAM_ALGO=$ZRAM_ALGO
LAST_CLEAN_TIME=$LAST_CLEAN_TIME
LAST_TRIM_TIME=$LAST_TRIM_TIME
LAST_APPLY_TIME=$LAST_APPLY_TIME
EOF
}

cmd_get_log() {
  load_config
  if [ -s "$LOG_FILE" ]; then
    tail -n 60 "$LOG_FILE" 2>/dev/null
  else
    t '(Chưa có nhật ký)' '(No log entries yet)' '（暂无日志）' '(Журнал пуст)'
  fi
}

cmd_clear_log() {
  load_config
  rm -f "$LOG_FILE" 2>/dev/null || true
  echo "OK=$(t 'Đã xóa nhật ký.' 'Log cleared.' '日志已清空。' 'Журнал очищен.')"
}

# =========================================================
# ROUTER
# =========================================================
case "$1" in
  status)          cmd_status "$2" ;;
  snapshot)        cmd_snapshot ;;
  apply)           shift; cmd_apply "$@" ;;
  restore_kernel)  cmd_restore_kernel ;;
  set_config)      shift; cmd_set_config "$1" "$2" ;;
  apply_zram_boot) cmd_apply_zram boot ;;
  apply_zram)      cmd_apply_zram manual ;;
  boost_ram)       cmd_boost_ram ;;
  clean_cache)     cmd_clean_cache ;;
  trim_f2fs)       cmd_trim_f2fs ;;
  art_cleanup)     cmd_art_cleanup ;;
  quick_all)       cmd_quick_all ;;
  get_log)         cmd_get_log ;;
  clear_log)       cmd_clear_log ;;
  *)
    echo "Usage: $0 {status [lite]|snapshot|apply [profile]|restore_kernel|set_config <k> <v>|apply_zram|boost_ram|clean_cache|trim_f2fs|art_cleanup|quick_all|get_log|clear_log}"
    exit 1
    ;;
esac
