#!/system/bin/sh
# ramopt.sh — Core engine cho RAM & Storage Optimizer v2.6.3 (@huyzxr)
# Tương thích POSIX /system/bin/sh (mksh 32-bit, toybox, busybox, Magisk, KernelSU, APatch)

MOD_VER="2.6.3"
DATA_DIR="/data/adb/ram_storage_opt"
CFG_FILE="$DATA_DIR/config.conf"
SNAP_FILE="$DATA_DIR/stock_snapshot.conf"
LOG_FILE="$DATA_DIR/runtime.log"
STATE_FILE="$DATA_DIR/state.conf"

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

# Giá trị mặc định thuần tối ưu RAM, ZRAM & Bộ nhớ UFS/F2FS
PROFILE="balanced"
LANG_UI="auto"
MGLRU="1"
VMA_RA_OFF="1"
OOM_RANKER="1"
PHANTOM_FIX="0"
IO_SCHED="auto"
ZRAM_CUSTOM="0"
ZRAM_SIZE_GB="12"
ZRAM_ALGO="lz4"

LAST_CLEAN_TIME=""
LAST_TRIM_TIME=""
LAST_APPLY_TIME=""

# mksh của Android không có printf dựng sẵn (mỗi lần gọi là một tiến trình toybox), nhưng có print
if [ -n "$KSH_VERSION" ]; then
  out() { print -nr -- "$1"; }
else
  out() { printf '%s' "$1"; }
fi

ensure_dirs() {
  [ -d "$DATA_DIR" ] || mkdir -p "$DATA_DIR" 2>/dev/null || true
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

t() {
  case "$(eff_lang)" in
    vi) out "$1" ;;
    zh) out "$3" ;;
    ru) out "$4" ;;
    *)  out "$2" ;;
  esac
}

load_config() {
  if [ -f "$CFG_FILE" ]; then
    while IFS='=' read -r _k _v; do
      case "$_k" in
        PROFILE) PROFILE="$_v" ;;
        LANG_UI) LANG_UI="$_v" ;;
        MGLRU) MGLRU="$_v" ;;
        VMA_RA_OFF) VMA_RA_OFF="$_v" ;;
        OOM_RANKER) OOM_RANKER="$_v" ;;
        PHANTOM_FIX) PHANTOM_FIX="$_v" ;;
        IO_SCHED) IO_SCHED="$_v" ;;
        ZRAM_CUSTOM) ZRAM_CUSTOM="$_v" ;;
        ZRAM_SIZE_GB) ZRAM_SIZE_GB="$_v" ;;
        ZRAM_ALGO) ZRAM_ALGO="$_v" ;;
      esac
    done < "$CFG_FILE"
  fi
  if [ -f "$STATE_FILE" ]; then
    while IFS='=' read -r _k _v; do
      case "$_k" in
        LAST_CLEAN_TIME) LAST_CLEAN_TIME="$_v" ;;
        LAST_TRIM_TIME) LAST_TRIM_TIME="$_v" ;;
        LAST_APPLY_TIME) LAST_APPLY_TIME="$_v" ;;
      esac
    done < "$STATE_FILE"
  fi
}

save_config() {
  ensure_dirs
  cat <<EOF > "$CFG_FILE" 2>/dev/null
PROFILE=$PROFILE
LANG_UI=$LANG_UI
MGLRU=$MGLRU
VMA_RA_OFF=$VMA_RA_OFF
OOM_RANKER=$OOM_RANKER
PHANTOM_FIX=$PHANTOM_FIX
IO_SCHED=$IO_SCHED
ZRAM_CUSTOM=$ZRAM_CUSTOM
ZRAM_SIZE_GB=$ZRAM_SIZE_GB
ZRAM_ALGO=$ZRAM_ALGO
PURE_RAM_V25=1
EOF
}

save_state() {
  ensure_dirs
  cat <<EOF > "$STATE_FILE" 2>/dev/null
LAST_CLEAN_TIME=$LAST_CLEAN_TIME
LAST_TRIM_TIME=$LAST_TRIM_TIME
LAST_APPLY_TIME=$LAST_APPLY_TIME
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

write_sched() {
  _qpath="$1"
  _want="$2"
  [ -r "$_qpath" ] || return 1
  _avail="$(cat "$_qpath" 2>/dev/null)"
  if has_token "$_avail" "$_want"; then
    write_node "$_qpath" "$_want"
    return $?
  fi
  return 1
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
  P_PRIME="$3"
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
# 1. SNAPSHOT THÔNG SỐ GỐC HỆ THỐNG (RAM / MGLRU / UFS / F2FS)
# =========================================================
cmd_snapshot() {
  ensure_dirs
  [ -f "$SNAP_FILE" ] && return 0

  _f2fs="$(detect_f2fs_dev)"
  _blks="$(detect_storage_blocks)"
  _first_blk="${_blks%% *}"
  _sched_raw=""
  [ -n "$_first_blk" ] && _sched_raw="$(read_node "/sys/block/$_first_blk/queue/scheduler")"
  _sched_cur="$(extract_bracketed "$_sched_raw")"

  cat <<EOF > "$SNAP_FILE" 2>/dev/null
STK_SWAPPINESS=$(read_node /proc/sys/vm/swappiness || echo 100)
STK_VFS_CACHE=$(read_node /proc/sys/vm/vfs_cache_pressure || echo 100)
STK_DIRTY_RATIO=$(read_node /proc/sys/vm/dirty_ratio || echo 20)
STK_DIRTY_BG=$(read_node /proc/sys/vm/dirty_background_ratio || echo 5)
STK_DIRTY_EXPIRE=$(read_node /proc/sys/vm/dirty_expire_centisecs || echo 200)
STK_DIRTY_WB=$(read_node /proc/sys/vm/dirty_writeback_centisecs || echo 500)
STK_MIN_FREE=$(read_node /proc/sys/vm/min_free_kbytes || echo 16384)
STK_WM_SCALE=$(read_node /proc/sys/vm/watermark_scale_factor || echo 48)
STK_WM_BOOST=$(read_node /proc/sys/vm/watermark_boost_factor || echo 0)
STK_PAGE_CLUSTER=$(read_node /proc/sys/vm/page-cluster || echo 0)
STK_COMPACT_PROACT=$(read_node /proc/sys/vm/compaction_proactiveness || echo 0)
STK_STAT_INTERVAL=$(read_node /proc/sys/vm/stat_interval || echo 1)
STK_MGLRU_EN=$(read_node /sys/kernel/mm/lru_gen/enabled || echo 0x0000)
STK_MGLRU_TTL=$(read_node /sys/kernel/mm/lru_gen/min_ttl_ms || echo 0)
STK_VMA_RA=$(read_node /sys/kernel/mm/swap/vma_ra_enabled || echo true)
STK_UFS_SCHED=${_sched_cur:-vkyber}
STK_UFS_RA=$([ -n "$_first_blk" ] && read_node "/sys/block/$_first_blk/queue/read_ahead_kb" || echo 1024)
STK_UFS_NR=$([ -n "$_first_blk" ] && read_node "/sys/block/$_first_blk/queue/nr_requests" || echo 96)
STK_UFS_IOSTATS=$([ -n "$_first_blk" ] && read_node "/sys/block/$_first_blk/queue/iostats" || echo 1)
STK_DM_RA=$([ -n "$_f2fs" ] && read_node "/sys/block/$_f2fs/queue/read_ahead_kb" || echo 256)
STK_F2FS_IOSTAT=$([ -n "$_f2fs" ] && read_node "/sys/fs/f2fs/$_f2fs/iostat_enable" || echo 1)
STK_F2FS_RAM_THRESH=$([ -n "$_f2fs" ] && read_node "/sys/fs/f2fs/$_f2fs/ram_thresh" || echo 1)
EOF
  log_msg "Saved factory snapshot (RAM/MGLRU/UFS/F2FS)."
}

load_snapshot() {
  STK_SWAPPINESS=100; STK_VFS_CACHE=100; STK_DIRTY_RATIO=20; STK_DIRTY_BG=5
  STK_DIRTY_EXPIRE=200; STK_DIRTY_WB=500; STK_MIN_FREE=16384; STK_WM_SCALE=48
  STK_WM_BOOST=0; STK_PAGE_CLUSTER=0; STK_COMPACT_PROACT=0; STK_STAT_INTERVAL=1
  STK_MGLRU_EN=0; STK_MGLRU_TTL=0; STK_VMA_RA=true
  STK_UFS_SCHED=vkyber; STK_UFS_RA=1024; STK_UFS_NR=96; STK_UFS_IOSTATS=1
  STK_DM_RA=256; STK_F2FS_IOSTAT=1; STK_F2FS_RAM_THRESH=1

  if [ -f "$SNAP_FILE" ]; then
    while IFS='=' read -r _k _v; do
      case "$_k" in
        STK_SWAPPINESS) STK_SWAPPINESS="$_v" ;;
        STK_VFS_CACHE) STK_VFS_CACHE="$_v" ;;
        STK_DIRTY_RATIO) STK_DIRTY_RATIO="$_v" ;;
        STK_DIRTY_BG) STK_DIRTY_BG="$_v" ;;
        STK_DIRTY_EXPIRE) STK_DIRTY_EXPIRE="$_v" ;;
        STK_DIRTY_WB) STK_DIRTY_WB="$_v" ;;
        STK_MIN_FREE) STK_MIN_FREE="$_v" ;;
        STK_WM_SCALE) STK_WM_SCALE="$_v" ;;
        STK_WM_BOOST) STK_WM_BOOST="$_v" ;;
        STK_PAGE_CLUSTER) STK_PAGE_CLUSTER="$_v" ;;
        STK_COMPACT_PROACT) STK_COMPACT_PROACT="$_v" ;;
        STK_STAT_INTERVAL) STK_STAT_INTERVAL="$_v" ;;
        STK_MGLRU_EN) STK_MGLRU_EN="$_v" ;;
        STK_MGLRU_TTL) STK_MGLRU_TTL="$_v" ;;
        STK_VMA_RA) STK_VMA_RA="$_v" ;;
        STK_UFS_SCHED) STK_UFS_SCHED="$_v" ;;
        STK_UFS_RA) STK_UFS_RA="$_v" ;;
        STK_UFS_NR) STK_UFS_NR="$_v" ;;
        STK_UFS_IOSTATS) STK_UFS_IOSTATS="$_v" ;;
        STK_DM_RA) STK_DM_RA="$_v" ;;
        STK_F2FS_IOSTAT) STK_F2FS_IOSTAT="$_v" ;;
        STK_F2FS_RAM_THRESH) STK_F2FS_RAM_THRESH="$_v" ;;
      esac
    done < "$SNAP_FILE"
  fi
}

# =========================================================
# 2A. THAM SỐ TỪNG CHẾ ĐỘ & HÀM ÁP DỤNG RIÊNG TỪNG TÍNH NĂNG
# (cmd_apply gọi tất cả; bật/tắt 1 công tắc trong WebUI chỉ gọi đúng 1 hàm)
# =========================================================
load_profile_params() {
  # Tự động nhận diện bậc dung lượng RAM để tinh chỉnh swappiness & max_cached tối ưu nhất
  read_meminfo
  _ram_gb=$(( (MEM_TOTAL_KB + 524288) / 1048576 ))
  [ "$_ram_gb" -lt 4 ] && _ram_gb=8

  # Tham số thuần RAM & Bộ nhớ v2.6.1 (Low-Churn: giảm swap liên tục, dm-* 128KB RA cho đọc ngẫu nhiên)
  case "$PROFILE" in
    multitask)
      # v2.6.1: hạ swappiness & số app cached để ZRAM không nén/giải nén liên tục (bớt việc cho CPU)
      if [ "$_ram_gb" -ge 10 ]; then
        P_SWAP=70; P_MAX_CACHED=160
      elif [ "$_ram_gb" -ge 8 ]; then
        P_SWAP=85; P_MAX_CACHED=128
      else
        P_SWAP=100; P_MAX_CACHED=96
      fi
      P_VFS=45; P_DIRTY=15; P_DIRTY_BG=3; P_EXPIRE=300; P_WB=500
      P_MINFREE=16384; P_WMSCALE=48; P_COMPACT=0; P_STAT=5; P_TTL=1500
      P_SCHED="vkyber"; P_UFS_RA=256; P_UFS_NR=128; P_DM_RA=128
      P_F2FS_RAM=2
      ;;
    gaming)
      # Gaming thuần RAM & I/O: đệm ~110MB, UFS none & 0 nén đột ngột giữa trận.
      # v2.6.1: swappiness 50/60 thay vì 30 để không xả cache texture/asset của game trước (tránh load lại map)
      if [ "$_ram_gb" -ge 10 ]; then
        P_MAX_CACHED=48; P_SWAP=60
      else
        P_MAX_CACHED=32; P_SWAP=50
      fi
      P_VFS=60; P_DIRTY=20; P_DIRTY_BG=5; P_EXPIRE=500; P_WB=1000
      P_MINFREE=32768; P_WMSCALE=96; P_COMPACT=0; P_STAT=10; P_TTL=1000
      P_SCHED="none"; P_UFS_RA=256; P_UFS_NR=256; P_DM_RA=256
      P_F2FS_RAM=1
      ;;
    *) # balanced
      PROFILE="balanced"
      if [ "$_ram_gb" -ge 10 ]; then
        P_SWAP=55; P_MAX_CACHED=128
      elif [ "$_ram_gb" -ge 8 ]; then
        P_SWAP=65; P_MAX_CACHED=96
      else
        P_SWAP=75; P_MAX_CACHED=64
      fi
      P_VFS=50; P_DIRTY=15; P_DIRTY_BG=3; P_EXPIRE=300; P_WB=500
      P_MINFREE=24576; P_WMSCALE=64; P_COMPACT=0; P_STAT=5; P_TTL=1000
      P_SCHED="vkyber"; P_UFS_RA=256; P_UFS_NR=128; P_DM_RA=128
      P_F2FS_RAM=1
      ;;
  esac
}

apply_mglru() {
  [ -e /sys/kernel/mm/lru_gen/enabled ] || return 1
  if [ "$MGLRU" = "1" ]; then
    write_node /sys/kernel/mm/lru_gen/enabled 7 || write_node /sys/kernel/mm/lru_gen/enabled y || return 1
    write_node /sys/kernel/mm/lru_gen/min_ttl_ms "$P_TTL"
  else
    write_node /sys/kernel/mm/lru_gen/min_ttl_ms 0
    write_node /sys/kernel/mm/lru_gen/enabled 0
  fi
}

apply_vma_ra() {
  if [ "$VMA_RA_OFF" = "1" ]; then
    write_node /sys/kernel/mm/swap/vma_ra_enabled false
  else
    write_node /sys/kernel/mm/swap/vma_ra_enabled true
  fi
}

# Cần _blks (detect_storage_blocks). Trả về 1 nếu có ổ không nhận đúng scheduler đã chọn.
apply_io_sched() {
  _target_sched="$P_SCHED"
  [ "$IO_SCHED" != "auto" ] && [ -n "$IO_SCHED" ] && _target_sched="$IO_SCHED"
  _sched_rc=0
  [ -n "$_blks" ] || _sched_rc=1
  for _b in $_blks; do
    if ! write_sched "/sys/block/$_b/queue/scheduler" "$_target_sched"; then
      _sched_rc=1
      write_sched "/sys/block/$_b/queue/scheduler" kyber || write_sched "/sys/block/$_b/queue/scheduler" mq-deadline || true
    fi
  done
  return "$_sched_rc"
}

apply_oom_ranker() {
  if [ "$OOM_RANKER" = "1" ]; then
    cmd device_config put activity_manager use_oom_re_ranking true >/dev/null 2>&1
  else
    cmd device_config delete activity_manager use_oom_re_ranking >/dev/null 2>&1
  fi
}

apply_phantom() {
  if [ "$PHANTOM_FIX" = "1" ]; then
    settings put global settings_enable_monitor_phantom_procs false >/dev/null 2>&1
    cmd device_config put activity_manager max_phantom_processes 2147483647 >/dev/null 2>&1
  else
    settings delete global settings_enable_monitor_phantom_procs >/dev/null 2>&1
    cmd device_config delete activity_manager max_phantom_processes >/dev/null 2>&1
  fi
}

# =========================================================
# 2. ÁP DỤNG CHẾ ĐỘ TỐI ƯU RAM & BỘ NHỚ (v2.6.1 — Zero-Stall, Low-Churn)
# =========================================================
cmd_apply() {
  load_config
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
        echo "ERROR=Chế độ không hợp lệ: $1"
        return 1
        ;;
    esac
  fi

  cmd_snapshot
  load_snapshot

  _f2fs="$(detect_f2fs_dev)"
  _blks="$(detect_storage_blocks)"

  if [ "$PROFILE" = "stock" ]; then
    write_node /proc/sys/vm/swappiness "$STK_SWAPPINESS"
    write_node /proc/sys/vm/vfs_cache_pressure "$STK_VFS_CACHE"
    write_node /proc/sys/vm/dirty_ratio "$STK_DIRTY_RATIO"
    write_node /proc/sys/vm/dirty_background_ratio "$STK_DIRTY_BG"
    write_node /proc/sys/vm/dirty_expire_centisecs "$STK_DIRTY_EXPIRE"
    write_node /proc/sys/vm/dirty_writeback_centisecs "$STK_DIRTY_WB"
    write_node /proc/sys/vm/min_free_kbytes "$STK_MIN_FREE"
    write_node /proc/sys/vm/watermark_scale_factor "$STK_WM_SCALE"
    write_node /proc/sys/vm/watermark_boost_factor "$STK_WM_BOOST"
    write_node /proc/sys/vm/page-cluster "$STK_PAGE_CLUSTER"
    write_node /proc/sys/vm/compaction_proactiveness "$STK_COMPACT_PROACT"
    write_node /proc/sys/vm/stat_interval "$STK_STAT_INTERVAL"

    _mglru_num=0
    case "$STK_MGLRU_EN" in
      0|0x0|0x0000|n|N) _mglru_num=0 ;;
      *) _mglru_num=7 ;;
    esac
    write_node /sys/kernel/mm/lru_gen/enabled "$_mglru_num"
    write_node /sys/kernel/mm/lru_gen/min_ttl_ms "$STK_MGLRU_TTL"
    write_node /sys/kernel/mm/swap/vma_ra_enabled "$STK_VMA_RA"

    for _b in $_blks; do
      write_sched "/sys/block/$_b/queue/scheduler" "$STK_UFS_SCHED"
      write_node "/sys/block/$_b/queue/read_ahead_kb" "$STK_UFS_RA"
      write_node "/sys/block/$_b/queue/nr_requests" "$STK_UFS_NR"
      write_node "/sys/block/$_b/queue/iostats" "$STK_UFS_IOSTATS"
    done
    for _dm in /sys/block/dm-*; do
      [ -d "$_dm/queue" ] && write_node "$_dm/queue/read_ahead_kb" "$STK_DM_RA"
    done
    if [ -n "$_f2fs" ] && [ -d "/sys/fs/f2fs/$_f2fs" ]; then
      write_node "/sys/fs/f2fs/$_f2fs/iostat_enable" "$STK_F2FS_IOSTAT"
      write_node "/sys/fs/f2fs/$_f2fs/ram_thresh" "$STK_F2FS_RAM_THRESH"
      write_node "/sys/fs/f2fs/$_f2fs/gc_urgent" 0
    fi

    cmd device_config delete activity_manager max_cached_processes >/dev/null 2>&1 || true
    cmd device_config delete activity_manager use_oom_re_ranking >/dev/null 2>&1 || true
    cmd device_config delete activity_manager max_phantom_processes >/dev/null 2>&1 || true
    settings delete global settings_enable_monitor_phantom_procs >/dev/null 2>&1 || true

    LAST_APPLY_TIME="$(now_str)"
    save_state
    [ "$_silent" = "0" ] && log_msg "Restored Stock defaults (RAM/MGLRU/UFS/F2FS)."
    [ "$_silent" = "0" ] && echo "OK=$(t 'Đã khôi phục toàn bộ thông số gốc của máy (RAM, MGLRU, UFS, F2FS).' 'Restored all stock device defaults (RAM, MGLRU, UFS, F2FS).' '已完整恢复系统默认参数（RAM、MGLRU、UFS、F2FS）。' 'Восстановлены все заводские параметры (RAM, MGLRU, UFS, F2FS).')"
    return 0
  fi

  load_profile_params

  # --- A. RAM & VM TUNING ---
  if ! write_node /proc/sys/vm/swappiness "$P_SWAP"; then
    [ "$P_SWAP" -gt 100 ] && write_node /proc/sys/vm/swappiness 100
  fi
  write_node /proc/sys/vm/vfs_cache_pressure "$P_VFS"
  write_node /proc/sys/vm/dirty_ratio "$P_DIRTY"
  write_node /proc/sys/vm/dirty_background_ratio "$P_DIRTY_BG"
  write_node /proc/sys/vm/dirty_expire_centisecs "$P_EXPIRE"
  write_node /proc/sys/vm/dirty_writeback_centisecs "$P_WB"
  write_node /proc/sys/vm/min_free_kbytes "$P_MINFREE"
  write_node /proc/sys/vm/watermark_scale_factor "$P_WMSCALE"
  write_node /proc/sys/vm/watermark_boost_factor 0
  write_node /proc/sys/vm/page-cluster 0
  write_node /proc/sys/vm/compaction_proactiveness "$P_COMPACT"
  write_node /proc/sys/vm/stat_interval "$P_STAT"

  apply_mglru
  apply_vma_ra

  write_node /sys/kernel/mm/transparent_hugepage/enabled madvise
  write_node /sys/kernel/mm/transparent_hugepage/defrag never

  # --- B. UFS 4.0 & F2FS STORAGE TUNING ---
  apply_io_sched

  for _b in $_blks; do
    write_node "/sys/block/$_b/queue/read_ahead_kb" "$P_UFS_RA"
    write_node "/sys/block/$_b/queue/nr_requests" "$P_UFS_NR"
    write_node "/sys/block/$_b/queue/iostats" 0
    write_node "/sys/block/$_b/queue/add_random" 0
  done

  for _dm in /sys/block/dm-*; do
    [ -d "$_dm/queue" ] || continue
    write_node "$_dm/queue/read_ahead_kb" "$P_DM_RA"
    write_node "$_dm/queue/iostats" 0
    write_node "$_dm/queue/add_random" 0
  done

  _ufshc="$(detect_ufshc)"
  if [ -n "$_ufshc" ]; then
    [ -e "$_ufshc/wb_on" ] && write_node "$_ufshc/wb_on" 1
    [ -e "$_ufshc/enable_wb_buf_flush" ] && write_node "$_ufshc/enable_wb_buf_flush" 1
  fi

  if [ -n "$_f2fs" ] && [ -d "/sys/fs/f2fs/$_f2fs" ]; then
    write_node "/sys/fs/f2fs/$_f2fs/iostat_enable" 0
    write_node "/sys/fs/f2fs/$_f2fs/ram_thresh" "$P_F2FS_RAM"
    write_node "/sys/fs/f2fs/$_f2fs/gc_urgent" 0
  fi

  # --- C. ANDROID ACTIVITY MANAGER ---
  cmd device_config put activity_manager max_cached_processes "$P_MAX_CACHED" >/dev/null 2>&1 || true
  apply_oom_ranker
  apply_phantom

  LAST_APPLY_TIME="$(now_str)"
  save_state
  [ "$_silent" = "0" ] && log_msg "Applied profile=$PROFILE (${_ram_gb}GB tier: swap=$P_SWAP, vfs=$P_VFS, compact=$P_COMPACT, dm_ra=$P_DM_RA, cached=$P_MAX_CACHED, oom_rank=$OOM_RANKER, MGLRU=$MGLRU, SCHED=$_target_sched)."
  [ "$_silent" = "0" ] && echo "OK=$(t "Đã áp dụng chế độ $PROFILE thành công." "Applied profile '$PROFILE' successfully." "已成功应用模式：$PROFILE。" "Профиль «$PROFILE» успешно применён.")"
  return 0
}

# =========================================================
# 3. CẬP NHẬT TỪNG TÙY CHỌN CẤU HÌNH (WHITELIST AN TOÀN)
# =========================================================
cmd_set_config() {
  load_config
  # Tên biến riêng: _k/_v bị load_config, read_meminfo dùng lại
  _ckey="$1"
  _cval="$2"
  _reapply=1

  case "$_ckey" in
    PROFILE)
      case "$_cval" in balanced|multitask|gaming|stock) PROFILE="$_cval" ;; *) echo "ERROR=Invalid PROFILE"; return 1 ;; esac ;;
    LANG_UI)
      case "$_cval" in auto|vi|en|zh|ru) LANG_UI="$_cval"; _reapply=0 ;; *) echo "ERROR=Invalid LANG_UI"; return 1 ;; esac ;;
    MGLRU)
      case "$_cval" in 0|1) MGLRU="$_cval" ;; *) echo "ERROR=MGLRU phải là 0 hoặc 1"; return 1 ;; esac ;;
    VMA_RA_OFF)
      case "$_cval" in 0|1) VMA_RA_OFF="$_cval" ;; *) echo "ERROR=VMA_RA_OFF phải là 0 hoặc 1"; return 1 ;; esac ;;
    OOM_RANKER)
      case "$_cval" in 0|1) OOM_RANKER="$_cval" ;; *) echo "ERROR=OOM_RANKER phải là 0 hoặc 1"; return 1 ;; esac ;;
    PHANTOM_FIX)
      case "$_cval" in 0|1) PHANTOM_FIX="$_cval" ;; *) echo "ERROR=PHANTOM_FIX phải là 0 hoặc 1"; return 1 ;; esac ;;
    IO_SCHED)
      case "$_cval" in auto|vkyber|kyber|mq-deadline|bfq|none) IO_SCHED="$_cval" ;; *) echo "ERROR=IO_SCHED không hợp lệ"; return 1 ;; esac ;;
    ZRAM_CUSTOM)
      case "$_cval" in 0|1) ZRAM_CUSTOM="$_cval"; _reapply=0 ;; *) echo "ERROR=ZRAM_CUSTOM phải là 0 hoặc 1"; return 1 ;; esac ;;
    ZRAM_SIZE_GB)
      case "$_cval" in 4|6|8|10|12|16) ZRAM_SIZE_GB="$_cval"; _reapply=0 ;; *) echo "ERROR=Dung lượng ZRAM phải là 4, 6, 8, 10, 12 hoặc 16 GB"; return 1 ;; esac ;;
    ZRAM_ALGO)
      case "$_cval" in lz4|zstd|lzo-rle|lzo) ZRAM_ALGO="$_cval"; _reapply=0 ;; *) echo "ERROR=Thuật toán ZRAM không hợp lệ"; return 1 ;; esac ;;
    *)
      echo "ERROR=Khóa cấu hình không được hỗ trợ: $_ckey"
      return 1
      ;;
  esac

  save_config

  if [ "$_ckey" = "PROFILE" ]; then
    cmd_apply
    return $?
  fi

  _on="$(t 'Đã bật' 'Enabled' '已开启' 'Включено')"
  _off="$(t 'Đã tắt' 'Disabled' '已关闭' 'Выключено')"
  _st="$_off"; [ "$_cval" = "1" ] && _st="$_on"
  case "$_ckey" in
    MGLRU)       _label="$_st MGLRU" ;;
    # Công tắc này có nghĩa ngược: bật công tắc = tắt readahead
    VMA_RA_OFF)
      if [ "$_cval" = "1" ]; then _label="$_off Swap VMA Readahead"; else _label="$_on Swap VMA Readahead"; fi ;;
    OOM_RANKER)  _label="$_st $(t 'ưu tiên giữ app hay dùng' 'CacheOomRanker' '常用应用优先保留' 'CacheOomRanker')" ;;
    PHANTOM_FIX) _label="$_st $(t 'chống kill tiến trình nền' 'phantom process protection' '后台子进程保护' 'защита фоновых процессов')" ;;
    IO_SCHED)    _label="I/O Scheduler: $_cval" ;;
    ZRAM_CUSTOM) _label="$_st $(t 'ghi đè ZRAM' 'ZRAM override' 'ZRAM 覆盖' 'переопределение ZRAM')" ;;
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

  # Chỉ áp dụng đúng tính năng vừa đổi, không chạy lại toàn bộ chế độ
  load_profile_params
  case "$_ckey" in
    MGLRU)       apply_mglru ;;
    VMA_RA_OFF)  apply_vma_ra ;;
    OOM_RANKER)  apply_oom_ranker ;;
    PHANTOM_FIX) apply_phantom ;;
    IO_SCHED)    _blks="$(detect_storage_blocks)"; apply_io_sched ;;
  esac
  if [ $? -eq 0 ]; then
    LAST_APPLY_TIME="$(now_str)"
    save_state
    log_msg "Set $_ckey=$_cval"
    echo "OK=$_label"
  else
    log_msg "Set $_ckey=$_cval: saved but system rejected it"
    echo "WARN=$(t 'Đã lưu nhưng hệ thống không nhận thay đổi này' 'Saved, but the system did not accept this change' '已保存，但系统未接受此更改' 'Сохранено, но система не приняла изменение') ($_ckey)."
  fi
}

# =========================================================
# 4. CẤU HÌNH ZRAM AN TOÀN (CHỈ CHẠY KHI NGƯỜI DÙNG BẬT)
# =========================================================
cmd_apply_zram() {
  load_config
  _mode="$1"

  if [ "$ZRAM_CUSTOM" != "1" ]; then
    [ "$_mode" = "manual" ] && echo "OK=Đang dùng chế độ giữ ZRAM gốc hệ thống (OriginOS)."
    return 0
  fi

  if [ ! -d /sys/block/zram0 ]; then
    echo "ERROR=Không tìm thấy /sys/block/zram0 trên thiết bị."
    return 1
  fi

  _algos="$(read_node /sys/block/zram0/comp_algorithm)"
  if ! has_token "$_algos" "$ZRAM_ALGO"; then
    echo "ERROR=Kernel không hỗ trợ thuật toán ZRAM '$ZRAM_ALGO' (hỗ trợ: $_algos)."
    return 1
  fi

  _target_bytes="$(gb_to_bytes "$ZRAM_SIZE_GB")"
  if [ "$_target_bytes" = "0" ]; then
    echo "ERROR=Dung lượng ZRAM không hợp lệ: $ZRAM_SIZE_GB"
    return 1
  fi
  _cur_bytes="$(read_node /sys/block/zram0/disksize || echo 0)"
  _cur_algo="$(extract_bracketed "$_algos")"

  if [ "$_cur_bytes" = "$_target_bytes" ] && [ "$_cur_algo" = "$ZRAM_ALGO" ]; then
    [ "$_mode" = "manual" ] && echo "OK=ZRAM hiện đã đúng ${ZRAM_SIZE_GB} GB (${ZRAM_ALGO})."
    return 0
  fi

  read_meminfo
  _need_kb=$((SWAP_USED_KB + 1048576))
  if [ "$SWAP_USED_KB" -gt 0 ] && [ "$MEM_AVAIL_KB" -lt "$_need_kb" ]; then
    sync
    write_node /proc/sys/vm/drop_caches 3
    sleep 1
    read_meminfo
    _need_kb=$((SWAP_USED_KB + 786432))
    if [ "$MEM_AVAIL_KB" -lt "$_need_kb" ]; then
      _avmb=$((MEM_AVAIL_KB / 1024)); _swmb=$((SWAP_USED_KB / 1024))
      _msg="$(t "RAM trống (${_avmb} MB) chưa đủ an toàn để swapoff ${_swmb} MB ZRAM lúc này. Cấu hình đã lưu và sẽ tự áp dụng khi khởi động lại máy!" "Available RAM (${_avmb} MB) is too low to safely swapoff ${_swmb} MB ZRAM right now. Config saved and will apply cleanly on reboot!" "当前可用内存（${_avmb} MB）不足以安全卸载 ${_swmb} MB ZRAM。配置已保存，将在下次重启后自动生效！" "Свободной ОЗУ (${_avmb} МБ) недостаточно для безопасного swapoff ${_swmb} МБ ZRAM сейчас. Настройки сохранены и применятся после перезагрузки!")"
      log_msg "Skipped live ZRAM reconfigure due to low free RAM."
      echo "WARN=$_msg"
      return 2
    fi
  fi

  _had_bd=0
  _bd_cur="$(read_node /sys/block/zram0/backing_dev || echo '')"
  if [ -n "$_bd_cur" ] && [ "$_bd_cur" != "none" ]; then
    _had_bd=1
  fi

  _had_zhp=0
  if [ -w /sys/block/zram0/zhp/zhpd_pause ]; then
    write_node /sys/block/zram0/zhp/zhpd_pause 1 && _had_zhp=1
  fi

  if grep -q '/dev/block/zram0' /proc/swaps 2>/dev/null; then
    if ! swapoff /dev/block/zram0 2>/dev/null; then
      [ "$_had_zhp" = "1" ] && write_node /sys/block/zram0/zhp/zhpd_pause 0
      log_msg "Lỗi: swapoff /dev/block/zram0 thất bại."
      echo "ERROR=Không thể tắt ZRAM hiện tại để cấu hình lại (hãy thử lại sau khi reboot)."
      return 1
    fi
  fi

  write_node /sys/block/zram0/reset 1
  write_node /sys/block/zram0/comp_algorithm "$ZRAM_ALGO"

  _cpus="$(grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo 8)"
  [ "$_cpus" -lt 1 ] && _cpus=4
  write_node /sys/block/zram0/max_comp_streams "$_cpus"

  # Ưu tiên lz4m (nhẹ CPU, đồng bộ OriginOS 6) trước zstd khi tái nén trang nguội
  if [ -e /sys/block/zram0/recomp_algorithm ] && [ "$ZRAM_ALGO" = "lz4" ]; then
    write_node /sys/block/zram0/recomp_algorithm "algo=lz4m priority=1" || \
    write_node /sys/block/zram0/recomp_algorithm "algo=zstd priority=1" || true
  fi

  write_node /sys/block/zram0/disksize "$_target_bytes"
  mkswap /dev/block/zram0 >/dev/null 2>&1
  swapon -p 32758 /dev/block/zram0 2>/dev/null || swapon /dev/block/zram0 2>/dev/null

  [ "$_had_zhp" = "1" ] && write_node /sys/block/zram0/zhp/zhpd_pause 0

  if [ "$_had_bd" = "1" ]; then
    log_msg "Applied custom ZRAM: ${ZRAM_SIZE_GB} GB (${ZRAM_ALGO}, ${_cpus} streams, pure in-RAM; detached backing_dev=${_bd_cur})."
    echo "OK=$(t "Đã đổi ZRAM sang ${ZRAM_SIZE_GB} GB (${ZRAM_ALGO}, thuần RAM — đã ngắt UFS backing_dev của RAM mở rộng)!" "Switched ZRAM to ${ZRAM_SIZE_GB} GB (${ZRAM_ALGO}, pure in-RAM — detached Extended RAM UFS backing_dev)!" "已切换 ZRAM 为 ${ZRAM_SIZE_GB} GB（${ZRAM_ALGO}，纯内存模式 — 已断开内存融合 UFS backing_dev）！" "ZRAM переключён на ${ZRAM_SIZE_GB} ГБ (${ZRAM_ALGO}, чистая ОЗУ — отключён UFS backing_dev Расширения ОЗУ)!")"
  else
    log_msg "Applied custom ZRAM: ${ZRAM_SIZE_GB} GB (${ZRAM_ALGO}, ${_cpus} streams)."
    echo "OK=$(t "Đã đổi ZRAM sang ${ZRAM_SIZE_GB} GB (${ZRAM_ALGO}) thành công!" "Switched ZRAM to ${ZRAM_SIZE_GB} GB (${ZRAM_ALGO}) successfully!" "已成功切换 ZRAM 为 ${ZRAM_SIZE_GB} GB（${ZRAM_ALGO}）！" "ZRAM успешно переключён на ${ZRAM_SIZE_GB} ГБ (${ZRAM_ALGO})!")"
  fi
  return 0
}

# =========================================================
# 5. GIẢI PHÓNG & NÉN RAM TỨC THÌ (ZERO-DOWNTIME)
# =========================================================
cmd_boost_ram() {
  read_meminfo
  read_zram_mm
  _avail_before="$MEM_AVAIL_KB"
  _zram_mem_kb_before="$(bytes_to_kb "$ZRAM_MEM_USED_BYTES")"
  _huge_before="$ZRAM_HUGE_PAGES"

  # v2.6.1: bỏ drop_caches=3 & compact_memory=1.
  # - drop_caches xóa page cache (vốn đã tính trong MemAvailable) → app mở lại phải đọc lại từ UFS, chậm hơn.
  # - compact_memory ép dồn bộ nhớ đồng bộ → khựng, trái với triết lý Zero-Stall (compaction=0).
  # Chỉ thu gọn phần ZRAM: nén lại trang "huge" (không nén được bằng lz4) bằng thuật toán phụ + zsmalloc compact.
  _recomp_ok=0
  if [ -w /sys/block/zram0/recompress ] && [ -n "$(read_node /sys/block/zram0/recomp_algorithm)" ]; then
    write_node /sys/block/zram0/recompress "type=huge" && _recomp_ok=1
  fi
  _compact_ok=0
  if [ -w /sys/block/zram0/compact ]; then
    write_node /sys/block/zram0/compact 1 && _compact_ok=1
  fi

  sleep 1
  read_meminfo
  read_zram_mm

  _zram_mem_kb_after="$(bytes_to_kb "$ZRAM_MEM_USED_BYTES")"
  _gain_kb=$((MEM_AVAIL_KB - _avail_before))
  _gain_mb=$((_gain_kb / 1024))
  _zram_saved_kb=$((_zram_mem_kb_before - _zram_mem_kb_after))
  _zram_saved_mb=$((_zram_saved_kb / 1024))
  _huge_reduced=$((_huge_before - ZRAM_HUGE_PAGES))
  [ "$_huge_reduced" -lt 0 ] && _huge_reduced=0

  _sign="+"
  if [ "$_gain_mb" -lt 0 ]; then _sign=""; fi

  load_config
  log_msg "Boost RAM: avail ${_sign}${_gain_mb} MB (now $((MEM_AVAIL_KB / 1024)) MB), ZRAM compacted ${_zram_saved_mb} MB."
  _curmb=$((MEM_AVAIL_KB / 1024))
  echo "OK=$(t "RAM khả dụng: ${_curmb} MB (${_sign}${_gain_mb} MB) · ZRAM thu gọn: ${_zram_saved_mb} MB · Trang huge nén lại: ${_huge_reduced}" "Available RAM: ${_curmb} MB (${_sign}${_gain_mb} MB) · ZRAM saved: ${_zram_saved_mb} MB · Recompressed huge pages: ${_huge_reduced}" "可用内存：${_curmb} MB（${_sign}${_gain_mb} MB）· ZRAM 缩减：${_zram_saved_mb} MB · 重压缩大页：${_huge_reduced}" "Доступно ОЗУ: ${_curmb} МБ (${_sign}${_gain_mb} МБ) · Сжато ZRAM: ${_zram_saved_mb} МБ · Пересжато huge-страниц: ${_huge_reduced}")"
}

# =========================================================
# 6. DỌN CACHE RÁC & LOG HỆ THỐNG (AN TOÀN 100%)
# =========================================================
cmd_clean_cache() {
  load_config
  _mnt="$(detect_data_mount)"
  set -- $(get_fs_kb "$_mnt")
  _avail_before="$3"

  _log_files=0
  _ext_dirs=0

  # v2.6.1: Smart trim — chỉ gọi pm trim-caches khi /data trống < 10%, và chỉ xóa cache app vừa đủ
  # để đạt 15% trống (thay vì xóa sạch cache nội bộ của mọi app → app phải tạo lại, tốn ghi UFS).
  _trim_note=0
  _tot_kb="$1"; _fre_kb="$3"
  case "$_tot_kb$_fre_kb" in ''|*[!0-9]*) _tot_kb=0; _fre_kb=0 ;; esac
  if [ "$_tot_kb" -gt 0 ] && command -v pm >/dev/null 2>&1; then
    _low_kb=$((_tot_kb / 100 * 10))
    if [ "$_fre_kb" -lt "$_low_kb" ]; then
      _tgt_kb=$((_tot_kb / 100 * 15))
      pm trim-caches "${_tgt_kb}K" >/dev/null 2>&1 && _trim_note=1
    fi
  fi

  _ext_base=""
  if [ -d /data/media/0/Android/data ]; then
    _ext_base="/data/media/0/Android/data"
  elif [ -d /sdcard/Android/data ]; then
    _ext_base="/sdcard/Android/data"
  fi
  if [ -n "$_ext_base" ]; then
    for _cdir in "$_ext_base"/*/cache; do
      [ -d "$_cdir" ] || continue
      [ -L "$_cdir" ] && continue
      _had_item=0
      for _item in "$_cdir"/* "$_cdir"/.[!.]*; do
        [ -e "$_item" ] || [ -L "$_item" ] || continue
        rm -rf "$_item" 2>/dev/null && _had_item=1
      done
      [ "$_had_item" = "1" ] && _ext_dirs=$((_ext_dirs + 1))
    done
  fi

  for _ldir in /data/tombstones /data/anr /data/system/dropbox /data/vendor/tombstones; do
    [ -d "$_ldir" ] || continue
    for _f in "$_ldir"/*; do
      if [ -f "$_f" ] && [ ! -L "$_f" ]; then
        rm -f "$_f" 2>/dev/null && _log_files=$((_log_files + 1))
      fi
    done
  done

  sync
  sleep 1
  set -- $(get_fs_kb "$_mnt")
  _avail_after="$3"
  _freed_kb=$((_avail_after - _avail_before))
  [ "$_freed_kb" -lt 0 ] && _freed_kb=0
  _freed_mb=$((_freed_kb / 1024))

  LAST_CLEAN_TIME="$(now_str)"
  save_state
  log_msg "Safe cache & crash log clean: freed ~${_freed_mb} MB (${_ext_dirs} ext cache dirs, ${_log_files} crash/log files, smart_trim=${_trim_note})."
  echo "OK=$(t "Đã dọn an toàn ~${_freed_mb} MB trống thêm · ${_ext_dirs} app cache ngoài · ${_log_files} file crash/log hệ thống." "Safely freed ~${_freed_mb} MB · ${_ext_dirs} external cache dirs · ${_log_files} crash/log files." "已安全释放约 ${_freed_mb} MB · ${_ext_dirs} 个外部缓存目录 · ${_log_files} 个崩溃/日志文件。" "Безопасно очищено ~${_freed_mb} МБ · ${_ext_dirs} внешн. кэшей · ${_log_files} логов/крашей.")"
}

# =========================================================
# 7. FSTRIM + F2FS GC BURST AN TOÀN (TỰ KHÔI PHỤC gc_urgent=0)
# =========================================================
cmd_trim_f2fs() {
  load_config
  _f2fs="$(detect_f2fs_dev)"
  _f2fs_dir="/sys/fs/f2fs/$_f2fs"

  _dirty_before=0; _free_before=0
  if [ -n "$_f2fs" ] && [ -d "$_f2fs_dir" ]; then
    _dirty_before="$(read_node "$_f2fs_dir/dirty_segments" || echo 0)"
    _free_before="$(read_node "$_f2fs_dir/free_segments" || echo 0)"
  fi

  _trim_method="none"
  if command -v sm >/dev/null 2>&1; then
    sm fstrim >/dev/null 2>&1 && _trim_method="sm fstrim"
  fi
  if [ "$_trim_method" = "none" ] && command -v fstrim >/dev/null 2>&1; then
    fstrim /data >/dev/null 2>&1 && _trim_method="fstrim /data"
  fi

  _gc_ran=0
  if [ -n "$_f2fs" ] && [ -w "$_f2fs_dir/gc_urgent" ]; then
    _orig_sleep="$(read_node "$_f2fs_dir/gc_urgent_sleep_time" || echo 50)"
    _cleanup_gc() {
      write_node "$_f2fs_dir/gc_urgent" 0
      write_node "$_f2fs_dir/gc_urgent_sleep_time" "$_orig_sleep"
    }
    trap '_cleanup_gc; exit 130' INT TERM HUP
    write_node "$_f2fs_dir/gc_urgent_sleep_time" 50
    write_node "$_f2fs_dir/gc_urgent" 1 && _gc_ran=1
    sleep 6
    _cleanup_gc
    trap - INT TERM HUP
  fi

  _dirty_after=0; _free_after=0
  if [ -n "$_f2fs" ] && [ -d "$_f2fs_dir" ]; then
    _dirty_after="$(read_node "$_f2fs_dir/dirty_segments" || echo 0)"
    _free_after="$(read_node "$_f2fs_dir/free_segments" || echo 0)"
  fi

  _dirty_diff=$((_dirty_before - _dirty_after))
  _free_diff=$((_free_after - _free_before))

  LAST_TRIM_TIME="$(now_str)"
  save_state
  log_msg "FSTRIM ($_trim_method) & F2FS GC ($_f2fs, ran=$_gc_ran): dirty $_dirty_before->$_dirty_after, free $_free_before->$_free_after."
  echo "OK=$(t "TRIM (${_trim_method}) & F2FS GC xong · Dirty segs: ${_dirty_before} → ${_dirty_after} (giảm ${_dirty_diff}) · Free segs: ${_free_before} → ${_free_after} (+${_free_diff})" "TRIM (${_trim_method}) & F2FS GC done · Dirty segs: ${_dirty_before} → ${_dirty_after} (-${_dirty_diff}) · Free segs: ${_free_before} → ${_free_after} (+${_free_diff})" "TRIM（${_trim_method}）与 F2FS GC 完成 · 脏段：${_dirty_before} → ${_dirty_after}（减少 ${_dirty_diff}）· 空闲段：+${_free_diff}" "TRIM (${_trim_method}) и F2FS GC готовы · Грязные сегм.: ${_dirty_before} → ${_dirty_after} (-${_dirty_diff}) · Свободные: +${_free_diff}")"
}

# =========================================================
# 8. DỌN RÁC ODEX/ART MỒ CÔI (AN TOÀN BỘ NHỚ)
# =========================================================
cmd_art_cleanup() {
  load_config
  if command -v pm >/dev/null 2>&1; then
    _out="$(pm art cleanup 2>&1)"
    if [ $? -eq 0 ]; then
      log_msg "Ran pm art cleanup."
      echo "OK=$(t 'Đã dọn sạch các tệp biên dịch ART/ODEX thừa an toàn.' 'Cleaned orphaned ART/ODEX compilation artifacts safely.' '已安全清理残留的 ART/ODEX 编译文件。' 'Лишние файлы компиляции ART/ODEX безопасно очищены.')"
      return 0
    fi
  fi
  echo "WARN=$(t "Thiết bị hoặc phiên bản Android không hỗ trợ 'pm art cleanup'." "This device/Android version does not support 'pm art cleanup'." "当前设备或系统版本不支持 pm art cleanup。" "Устройство или версия Android не поддерживает 'pm art cleanup'.")"
}

# =========================================================
# 9. TỐI ƯU NHANH TOÀN DIỆN (ACTION.SH & WEBUI)
# =========================================================
cmd_quick_all() {
  load_config
  echo "============================================"
  echo "  RAM & Storage Optimizer v${MOD_VER} (@huyzxr)"
  echo "  $(t 'Chế độ' 'Profile' '当前模式' 'Профиль'): ${PROFILE} · MGLRU=${MGLRU} VMA_RA_OFF=${VMA_RA_OFF}"
  echo "============================================"
  echo "[1/4] $(t "Đồng bộ cấu hình RAM & Bộ nhớ (${PROFILE})..." "Syncing RAM & Storage kernel tweaks (${PROFILE})..." "同步内存与存储内核参数（${PROFILE}）..." "Синхронизация параметров RAM и памяти (${PROFILE})...")"
  cmd_apply --silent
  echo "  -> $(t 'Đã đồng bộ RAM, MGLRU & UFS/F2FS.' 'Synced RAM, MGLRU & UFS/F2FS.' '已同步 RAM、MGLRU 与 UFS/F2FS。' 'Синхронизированы RAM, MGLRU и UFS/F2FS.')"
  echo "[2/4] $(t 'Giải phóng & nén RAM / ZRAM...' 'Boosting & compacting RAM / ZRAM...' '释放并压缩 RAM / ZRAM...' 'Очистка и сжатие ОЗУ / ZRAM...')"
  _r1="$(cmd_boost_ram)"
  echo "  -> ${_r1#OK=}"
  echo "[3/4] $(t 'Dọn cache rác & file crash/log an toàn...' 'Cleaning app cache & crash logs safely...' '安全清理应用缓存与崩溃日志...' 'Безопасная очистка кэша и краш-логов...')"
  _r2="$(cmd_clean_cache)"
  echo "  -> ${_r2#OK=}"
  echo "[4/4] $(t 'Chạy FSTRIM & F2FS GC tối ưu UFS...' 'Running FSTRIM & F2FS GC...' '执行 FSTRIM 与 F2FS 垃圾回收...' 'Выполнение FSTRIM и F2FS GC...')"
  _r3="$(cmd_trim_f2fs)"
  echo "  -> ${_r3#OK=}"
  echo "============================================"
  echo "$(t 'Hoàn tất tối ưu toàn diện!' 'All-in-one optimization complete!' '一键全面优化已完成！' 'Комплексная оптимизация завершена!')"
  echo "============================================"
}

# =========================================================
# 10. XUẤT TRẠNG THÁI TRỰC TIẾP (KEY=VALUE CHO WEBUI)
# =========================================================
cmd_status() {
  _lite=0
  [ "$1" = "lite" ] && _lite=1
  load_config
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

  _mnt="$(detect_data_mount)"
  set -- $(get_fs_kb "$_mnt")
  _d_tot="$1"; _d_used="$2"; _d_avail="$3"; _d_pct="$4"

  _blks="$(detect_storage_blocks)"
  _fb="${_blks%% *}"
  _ufs_scheds=""; _ufs_sched=""; _ufs_ra=""; _ufs_nr=""; _ufs_iostat=""
  if [ -n "$_fb" ]; then
    _ufs_scheds="$(read_node "/sys/block/$_fb/queue/scheduler")"
    _ufs_sched="$(extract_bracketed "$_ufs_scheds")"
    _ufs_ra="$(read_node "/sys/block/$_fb/queue/read_ahead_kb")"
    _ufs_nr="$(read_node "/sys/block/$_fb/queue/nr_requests")"
    _ufs_iostat="$(read_node "/sys/block/$_fb/queue/iostats")"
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
  _f2fs_iostat=""; _f2fs_gc_mode=""; _f2fs_discard=0
  if [ -n "$_f2fs" ]; then
    _dm_ra="$(read_node "/sys/block/$_f2fs/queue/read_ahead_kb" || echo '')"
    _fd="/sys/fs/f2fs/$_f2fs"
    _f2fs_dirty="$(read_node "$_fd/dirty_segments" || echo 0)"
    _f2fs_free="$(read_node "$_fd/free_segments" || echo 0)"
    _f2fs_iostat="$(read_node "$_fd/iostat_enable" || echo '')"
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
    _am_cached="$(cmd device_config get activity_manager max_cached_processes 2>/dev/null | tr -d '\r\n')"
    [ "$_am_cached" = "null" ] && _am_cached=""
    _am_ranker="$(cmd device_config get activity_manager use_oom_re_ranking 2>/dev/null | tr -d '\r\n')"
    [ "$_am_ranker" = "null" ] && _am_ranker=""
    echo "AM_MAX_CACHED=$_am_cached"
    echo "AM_OOM_RERANK=$_am_ranker"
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
VM_SWAPPINESS=$(read_node /proc/sys/vm/swappiness || echo '')
VM_VFS_CACHE=$(read_node /proc/sys/vm/vfs_cache_pressure || echo '')
VM_DIRTY_RATIO=$(read_node /proc/sys/vm/dirty_ratio || echo '')
VM_DIRTY_BG_RATIO=$(read_node /proc/sys/vm/dirty_background_ratio || echo '')
VM_MIN_FREE_KB=$(read_node /proc/sys/vm/min_free_kbytes || echo '')
VM_WATERMARK_SCALE=$(read_node /proc/sys/vm/watermark_scale_factor || echo '')
VM_PAGE_CLUSTER=$(read_node /proc/sys/vm/page-cluster || echo '')
VM_COMPACT_PROACT=$(read_node /proc/sys/vm/compaction_proactiveness || echo '')
VM_STAT_INTERVAL=$(read_node /proc/sys/vm/stat_interval || echo '')
SWAP_VMA_RA=$(read_node /sys/kernel/mm/swap/vma_ra_enabled || echo 'N/A')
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
UFS_IOSTATS=$_ufs_iostat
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
F2FS_IOSTAT=$_f2fs_iostat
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
SYS_LANG=$(detect_sys_lang)
CFG_MGLRU=$MGLRU
CFG_VMA_RA_OFF=$VMA_RA_OFF
CFG_OOM_RANKER=$OOM_RANKER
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
  if [ -f "$LOG_FILE" ]; then
    tail -n 60 "$LOG_FILE" 2>/dev/null
  else
    echo "(Chưa có nhật ký hoạt động)"
  fi
}

cmd_clear_log() {
  rm -f "$LOG_FILE" 2>/dev/null || true
  echo "OK=Đã xóa nhật ký."
}

# =========================================================
# ROUTER
# =========================================================
case "$1" in
  status)          cmd_status "$2" ;;
  snapshot)        cmd_snapshot ;;
  apply)           shift; cmd_apply "$@" ;;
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
    echo "Usage: $0 {status [lite]|snapshot|apply [profile]|set_config <k> <v>|apply_zram|boost_ram|clean_cache|trim_f2fs|art_cleanup|quick_all|get_log|clear_log}"
    exit 1
    ;;
esac
