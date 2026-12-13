#!/system/bin/sh
# ramopt.sh — Core engine cho RAM & Storage Optimizer v2.0.0 (@huyzxr)
# Tương thích POSIX /system/bin/sh (mksh 32-bit, toybox, busybox, Magisk, KernelSU, APatch)

MOD_VER="2.4.1"
DATA_DIR="/data/adb/ram_storage_opt"
CFG_FILE="$DATA_DIR/config.conf"
SNAP_FILE="$DATA_DIR/stock_snapshot.conf"
LOG_FILE="$DATA_DIR/runtime.log"
STATE_FILE="$DATA_DIR/state.conf"
ART_STATE_FILE="$DATA_DIR/art_job.state"
ART_PID_FILE="$DATA_DIR/art_job.pid"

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

# Giá trị mặc định tối ưu nhất v2.2.0 (chỉ bật tính năng thuần lợi ích, không gây nóng/tốn pin)
PROFILE="balanced"
LANG_UI="auto"
MGLRU="1"
VMA_RA_OFF="1"
PHANTOM_FIX="0"
IO_SCHED="auto"
CPU_OPT="0"
GPU_OPT="0"
NET_OPT="1"
ANIM_SCALE="stock"
ZRAM_CUSTOM="0"
ZRAM_SIZE_GB="12"
ZRAM_ALGO="lz4"

LAST_CLEAN_TIME=""
LAST_TRIM_TIME=""
LAST_APPLY_TIME=""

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
    vi*|VI*) printf 'vi' ;;
    zh*|ZH*) printf 'zh' ;;
    ru*|RU*) printf 'ru' ;;
    *) printf 'en' ;;
  esac
}

eff_lang() {
  case "$LANG_UI" in
    vi|en|zh|ru) printf '%s' "$LANG_UI" ;;
    *) detect_sys_lang ;;
  esac
}

t() {
  case "$(eff_lang)" in
    vi) printf '%s' "$1" ;;
    zh) printf '%s' "$3" ;;
    ru) printf '%s' "$4" ;;
    *)  printf '%s' "$2" ;;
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
        PHANTOM_FIX) PHANTOM_FIX="$_v" ;;
        IO_SCHED) IO_SCHED="$_v" ;;
        CPU_OPT) CPU_OPT="$_v" ;;
        GPU_OPT) GPU_OPT="$_v" ;;
        NET_OPT) NET_OPT="$_v" ;;
        ANIM_SCALE) ANIM_SCALE="$_v" ;;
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
PHANTOM_FIX=$PHANTOM_FIX
IO_SCHED=$IO_SCHED
CPU_OPT=$CPU_OPT
GPU_OPT=$GPU_OPT
NET_OPT=$NET_OPT
ANIM_SCALE=$ANIM_SCALE
ZRAM_CUSTOM=$ZRAM_CUSTOM
ZRAM_SIZE_GB=$ZRAM_SIZE_GB
ZRAM_ALGO=$ZRAM_ALGO
OPT_DEFAULTS_V22=1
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

read_node() {
  [ -r "$1" ] || return 1
  cat "$1" 2>/dev/null | tr '\t\n' '  ' | sed 's/[[:space:]]*$//'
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
        printf '%s' "$_tok"
        return 0
        ;;
    esac
  done
  printf '%s' ""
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
# TỰ ĐỘNG DÒ PHẦN CỨNG (F2FS, UFS, CPU POLICIES, UCLAMP, GPU)
# =========================================================
detect_data_mount() {
  if [ -d /data/media ] || [ -d /data/user ]; then
    printf '/data'
  elif [ -d /data ] && df -k /data >/dev/null 2>&1; then
    printf '/data'
  else
    printf '/'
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
      printf '%s' "$_base"
      return 0
    fi
  fi
  for _d in /sys/fs/f2fs/dm-* /sys/fs/f2fs/sd* /sys/fs/f2fs/mmcblk*; do
    if [ -d "$_d" ] && [ -f "$_d/dirty_segments" ]; then
      printf '%s' "${_d##*/}"
      return 0
    fi
  done
  printf ''
}

detect_ufshc() {
  for _u in /sys/devices/platform/soc/*.ufshc /sys/devices/platform/*.ufshc; do
    if [ -d "$_u" ]; then
      printf '%s' "$_u"
      return 0
    fi
  done
  printf ''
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
  printf '%s' "$_out"
}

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

detect_topapp_dir() {
  for _d in /dev/cpuctl/top-app /sys/fs/cgroup/top-app; do
    if [ -d "$_d" ] && [ -e "$_d/cpu.uclamp.min" ]; then
      printf '%s' "$_d"
      return 0
    fi
  done
  printf ''
}

pick_closest_freq() {
  _pol="$1"
  _target="$2"
  _fpath="/sys/devices/system/cpu/cpufreq/$_pol/scaling_available_frequencies"
  [ -r "$_fpath" ] || { printf '0'; return 0; }
  _best=0
  _best_diff=99999999
  for _f in $(cat "$_fpath" 2>/dev/null); do
    case "$_f" in ''|*[!0-9]*) continue ;; esac
    if [ "$_f" -ge "$_target" ]; then
      _diff=$((_f - _target))
    else
      _diff=$((_target - _f))
    fi
    if [ "$_diff" -lt "$_best_diff" ]; then
      _best_diff="$_diff"
      _best="$_f"
    fi
  done
  printf '%s' "$_best"
}

build_input_boost_vec() {
  _f_lit="$1"
  _b_idx="$2"
  _f_big="$3"
  _p_idx="$4"
  _f_prm="$5"
  _ncpu="$(grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo 8)"
  case "$_ncpu" in ''|*[!0-9]*) _ncpu=8 ;; esac
  _vec=""
  _i=0
  while [ "$_i" -lt "$_ncpu" ]; do
    _v=0
    if [ "$_i" = "0" ]; then
      _v="$_f_lit"
    elif [ -n "$_b_idx" ] && [ "$_i" = "$_b_idx" ]; then
      _v="$_f_big"
    elif [ -n "$_p_idx" ] && [ "$_i" = "$_p_idx" ]; then
      _v="$_f_prm"
    fi
    _vec="${_vec:+$_vec }$_v"
    _i=$((_i + 1))
  done
  printf '%s' "$_vec"
}

write_walt_migrate() {
  _up_in="$1"
  _dn_in="$2"
  [ -e /proc/sys/walt/sched_upmigrate ] || return 1
  _cur="$(read_node /proc/sys/walt/sched_upmigrate)"
  set -- $_cur
  _cnt=$#
  if [ "$_cnt" -eq 2 ]; then
    set -- $_up_in; _up="$1 $2"
    set -- $_dn_in; _dn="$1 $2"
  else
    _up="$_up_in"
    _dn="$_dn_in"
  fi
  # Ghi down -> up -> down để luôn thỏa điều kiện kernel (down < up) theo cả 2 chiều tăng/giảm
  write_node /proc/sys/walt/sched_downmigrate "$_dn" || true
  write_node /proc/sys/walt/sched_upmigrate "$_up" || true
  write_node /proc/sys/walt/sched_downmigrate "$_dn" || true
}

hz_to_mhz() {
  _hz="$1"
  case "$_hz" in ''|*[!0-9]*) printf '0'; return 0 ;; esac
  if [ "${#_hz}" -le 6 ]; then
    printf '0'
  else
    printf '%s' "${_hz%??????}"
  fi
}

get_fs_kb() {
  _target="$1"
  _raw="$(df -k "$_target" 2>/dev/null | sed '1d' | tr '\n' ' ')"
  set -- $_raw
  if [ $# -ge 5 ]; then
    _t="$2"; _u="$3"; _a="$4"; _p="${5%%%}"
    case "$_t$_u$_a" in
      ''|*[!0-9]*) printf '0 0 0 0' ;;
      *) printf '%s %s %s %s' "$_t" "$_u" "$_a" "$_p" ;;
    esac
  else
    printf '0 0 0 0'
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
  case "$_b" in ''|*[!0-9]*) printf '0'; return 0 ;; esac
  if [ "${#_b}" -le 3 ]; then
    printf '0'
    return 0
  fi
  _k1000="${_b%???}"
  _k1000="${_k1000#"${_k1000%%[!0]*}"}"
  [ -z "$_k1000" ] && _k1000=0
  printf '%s' "$((_k1000 - (_k1000 / 128) * 3))"
}

gb_to_bytes() {
  case "$1" in
    4)  printf '4294967296' ;;
    6)  printf '6442450944' ;;
    8)  printf '8589934592' ;;
    10) printf '10737418240' ;;
    12) printf '12884901888' ;;
    16) printf '17179869184' ;;
    *)  printf '0' ;;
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

get_setting_or_default() {
  _ns="$1"; _key="$2"; _def="$3"
  _val="$(settings get "$_ns" "$_key" 2>/dev/null | tr -d '\r')"
  case "$_val" in
    ""|"null") printf '%s' "$_def" ;;
    *) printf '%s' "$_val" ;;
  esac
}

# =========================================================
# 1. SNAPSHOT THÔNG SỐ GỐC HỆ THỐNG (HỖ TRỢ NÂNG CẤP v1 -> v2)
# =========================================================
cmd_snapshot() {
  ensure_dirs
  _f2fs="$(detect_f2fs_dev)"
  _blks="$(detect_storage_blocks)"
  _first_blk="${_blks%% *}"
  detect_cpu_policies
  _topapp="$(detect_topapp_dir)"

  if [ ! -f "$SNAP_FILE" ]; then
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
  fi

  # Bổ sung phần snapshot v2 (CPU WALT, uclamp, GPU Adreno, TCP, Animation) nếu chưa có
  if ! grep -q '^SNAP_VER=2$' "$SNAP_FILE" 2>/dev/null; then
    cat <<EOF >> "$SNAP_FILE" 2>/dev/null
SNAP_VER=2
STK_SCHED_STATS=$(read_node /proc/sys/kernel/sched_schedstats || echo 1)
STK_WALT_UPMIGRATE=$(read_node /proc/sys/walt/sched_upmigrate || echo "71 95 95")
STK_WALT_DNMIGRATE=$(read_node /proc/sys/walt/sched_downmigrate || echo "65 85 85")
STK_INPUT_FREQ=$(read_node /proc/sys/walt/input_boost/input_boost_freq || echo "1113600 0 0 0 0 0 0 0")
STK_INPUT_MS=$(read_node /proc/sys/walt/input_boost/input_boost_ms || echo 120)
STK_P0_DOWN=$([ -n "$P_LITTLE" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_LITTLE/walt/down_rate_limit_us" || echo 0)
STK_P3_DOWN=$([ -n "$P_BIG" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_BIG/walt/down_rate_limit_us" || echo 0)
STK_P7_DOWN=$([ -n "$P_PRIME" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/walt/down_rate_limit_us" || echo 0)
STK_P0_HILOAD=$([ -n "$P_LITTLE" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_LITTLE/walt/hispeed_load" || echo 90)
STK_P3_HILOAD=$([ -n "$P_BIG" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_BIG/walt/hispeed_load" || echo 85)
STK_P7_HILOAD=$([ -n "$P_PRIME" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/walt/hispeed_load" || echo 85)
STK_UCLAMP_MIN=$([ -n "$_topapp" ] && read_node "$_topapp/cpu.uclamp.min" || echo 0)
STK_UCLAMP_LS=$([ -n "$_topapp" ] && read_node "$_topapp/cpu.uclamp.latency_sensitive" || echo 0)
STK_GPU_IDLE=$(read_node /sys/class/kgsl/kgsl-3d0/idle_timer || echo 80)
STK_GPU_BUS=$(read_node /sys/class/kgsl/kgsl-3d0/bus_split || echo 1)
STK_NET_SLOW=$(read_node /proc/sys/net/ipv4/tcp_slow_start_after_idle || echo 1)
STK_NET_TFO=$(read_node /proc/sys/net/ipv4/tcp_fastopen || echo 1)
STK_NET_LOWLAT=$(read_node /proc/sys/net/ipv4/tcp_low_latency || echo 0)
STK_NET_NOTSENT=$(read_node /proc/sys/net/ipv4/tcp_notsent_lowat || echo 4294967295)
STK_NET_QDISC=$(read_node /proc/sys/net/core/default_qdisc || echo pfifo_fast)
STK_ANIM_WIN=$(get_setting_or_default global window_animation_scale 1.0)
STK_ANIM_TRANS=$(get_setting_or_default global transition_animation_scale 1.0)
STK_ANIM_DUR=$(get_setting_or_default global animator_duration_scale 1.0)
EOF
    log_msg "Đã cập nhật bản sao lưu thông số gốc v2.0 (RAM/UFS/F2FS/CPU/GPU/TCP/Anim)."
  fi
}

load_snapshot() {
  STK_SWAPPINESS=100; STK_VFS_CACHE=100; STK_DIRTY_RATIO=20; STK_DIRTY_BG=5
  STK_DIRTY_EXPIRE=200; STK_DIRTY_WB=500; STK_MIN_FREE=16384; STK_WM_SCALE=48
  STK_WM_BOOST=0; STK_PAGE_CLUSTER=0; STK_COMPACT_PROACT=0; STK_STAT_INTERVAL=1
  STK_MGLRU_EN=0; STK_MGLRU_TTL=0; STK_VMA_RA=true
  STK_UFS_SCHED=vkyber; STK_UFS_RA=1024; STK_UFS_NR=96; STK_UFS_IOSTATS=1
  STK_DM_RA=256; STK_F2FS_IOSTAT=1; STK_F2FS_RAM_THRESH=1
  STK_SCHED_STATS=1; STK_WALT_UPMIGRATE="71 95 95"; STK_WALT_DNMIGRATE="65 85 85"
  STK_INPUT_FREQ="1113600 0 0 0 0 0 0 0"; STK_INPUT_MS=120
  STK_P0_DOWN=0; STK_P3_DOWN=0; STK_P7_DOWN=0
  STK_P0_HILOAD=90; STK_P3_HILOAD=85; STK_P7_HILOAD=85
  STK_UCLAMP_MIN=0; STK_UCLAMP_LS=0
  STK_GPU_IDLE=80; STK_GPU_BUS=1
  STK_NET_SLOW=1; STK_NET_TFO=1; STK_NET_LOWLAT=0; STK_NET_NOTSENT=4294967295; STK_NET_QDISC=pfifo_fast
  STK_ANIM_WIN=1.0; STK_ANIM_TRANS=1.0; STK_ANIM_DUR=1.0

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
        STK_SCHED_STATS) STK_SCHED_STATS="$_v" ;;
        STK_WALT_UPMIGRATE) STK_WALT_UPMIGRATE="$_v" ;;
        STK_WALT_DNMIGRATE) STK_WALT_DNMIGRATE="$_v" ;;
        STK_INPUT_FREQ) STK_INPUT_FREQ="$_v" ;;
        STK_INPUT_MS) STK_INPUT_MS="$_v" ;;
        STK_P0_DOWN) STK_P0_DOWN="$_v" ;;
        STK_P3_DOWN) STK_P3_DOWN="$_v" ;;
        STK_P7_DOWN) STK_P7_DOWN="$_v" ;;
        STK_P0_HILOAD) STK_P0_HILOAD="$_v" ;;
        STK_P3_HILOAD) STK_P3_HILOAD="$_v" ;;
        STK_P7_HILOAD) STK_P7_HILOAD="$_v" ;;
        STK_UCLAMP_MIN) STK_UCLAMP_MIN="$_v" ;;
        STK_UCLAMP_LS) STK_UCLAMP_LS="$_v" ;;
        STK_GPU_IDLE) STK_GPU_IDLE="$_v" ;;
        STK_GPU_BUS) STK_GPU_BUS="$_v" ;;
        STK_NET_SLOW) STK_NET_SLOW="$_v" ;;
        STK_NET_TFO) STK_NET_TFO="$_v" ;;
        STK_NET_LOWLAT) STK_NET_LOWLAT="$_v" ;;
        STK_NET_NOTSENT) STK_NET_NOTSENT="$_v" ;;
        STK_NET_QDISC) STK_NET_QDISC="$_v" ;;
        STK_ANIM_WIN) STK_ANIM_WIN="$_v" ;;
        STK_ANIM_TRANS) STK_ANIM_TRANS="$_v" ;;
        STK_ANIM_DUR) STK_ANIM_DUR="$_v" ;;
      esac
    done < "$SNAP_FILE"
  fi
}

restore_cpu_stock() {
  detect_cpu_policies
  _topapp="$(detect_topapp_dir)"
  write_walt_migrate "$STK_WALT_UPMIGRATE" "$STK_WALT_DNMIGRATE"
  write_node /proc/sys/walt/input_boost/input_boost_freq "$STK_INPUT_FREQ"
  write_node /proc/sys/walt/input_boost/input_boost_ms "$STK_INPUT_MS"
  if [ -n "$P_LITTLE" ]; then
    write_node "/sys/devices/system/cpu/cpufreq/$P_LITTLE/walt/down_rate_limit_us" "$STK_P0_DOWN"
    write_node "/sys/devices/system/cpu/cpufreq/$P_LITTLE/walt/hispeed_load" "$STK_P0_HILOAD"
  fi
  if [ -n "$P_BIG" ]; then
    write_node "/sys/devices/system/cpu/cpufreq/$P_BIG/walt/down_rate_limit_us" "$STK_P3_DOWN"
    write_node "/sys/devices/system/cpu/cpufreq/$P_BIG/walt/hispeed_load" "$STK_P3_HILOAD"
  fi
  if [ -n "$P_PRIME" ]; then
    write_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/walt/down_rate_limit_us" "$STK_P7_DOWN"
    write_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/walt/hispeed_load" "$STK_P7_HILOAD"
  fi
  if [ -n "$_topapp" ]; then
    write_node "$_topapp/cpu.uclamp.min" "$STK_UCLAMP_MIN"
    write_node "$_topapp/cpu.uclamp.latency_sensitive" "$STK_UCLAMP_LS"
  fi
}

restore_gpu_stock() {
  write_node /sys/class/kgsl/kgsl-3d0/idle_timer "$STK_GPU_IDLE"
  write_node /sys/class/kgsl/kgsl-3d0/bus_split "$STK_GPU_BUS"
}

restore_net_stock() {
  write_node /proc/sys/net/ipv4/tcp_slow_start_after_idle "$STK_NET_SLOW"
  write_node /proc/sys/net/ipv4/tcp_fastopen "$STK_NET_TFO"
  write_node /proc/sys/net/ipv4/tcp_low_latency "$STK_NET_LOWLAT"
  write_node /proc/sys/net/ipv4/tcp_notsent_lowat "$STK_NET_NOTSENT"
  write_node /proc/sys/net/core/default_qdisc "$STK_NET_QDISC"
}

restore_anim_stock() {
  if command -v settings >/dev/null 2>&1; then
    settings put global window_animation_scale "$STK_ANIM_WIN" >/dev/null 2>&1 || true
    settings put global transition_animation_scale "$STK_ANIM_TRANS" >/dev/null 2>&1 || true
    settings put global animator_duration_scale "$STK_ANIM_DUR" >/dev/null 2>&1 || true
  fi
}

# =========================================================
# 2. ÁP DỤNG CHẾ ĐỘ TỐI ƯU TOÀN DIỆN (v2.0.0)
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
  detect_cpu_policies
  _topapp="$(detect_topapp_dir)"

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

    write_node /proc/sys/kernel/sched_schedstats "$STK_SCHED_STATS"
    restore_cpu_stock
    restore_gpu_stock
    restore_net_stock
    restore_anim_stock

    cmd device_config delete activity_manager max_cached_processes >/dev/null 2>&1 || true
    cmd device_config delete activity_manager max_phantom_processes >/dev/null 2>&1 || true
    settings delete global settings_enable_monitor_phantom_procs >/dev/null 2>&1 || true

    LAST_APPLY_TIME="$(now_str)"
    save_state
    [ "$_silent" = "0" ] && log_msg "Restored Stock defaults."
    [ "$_silent" = "0" ] && echo "OK=$(t 'Đã khôi phục toàn bộ thông số gốc của máy (RAM, UFS, CPU, GPU, Mạng, Hoạt ảnh).' 'Restored all stock device defaults (RAM, UFS, CPU, GPU, Network, Animation).' '已完整恢复系统默认参数（RAM、UFS、CPU、GPU、网络、动画）。' 'Восстановлены все заводские параметры (RAM, UFS, CPU, GPU, сеть, анимации).')"
    return 0
  fi

  # Tham số theo từng chế độ tối ưu
  case "$PROFILE" in
    multitask)
      P_SWAP=130; P_VFS=65; P_DIRTY=15; P_DIRTY_BG=5; P_EXPIRE=300; P_WB=500
      P_MINFREE=16384; P_WMSCALE=48; P_COMPACT=15; P_STAT=5; P_TTL=1500
      P_SCHED="vkyber"; P_UFS_RA=128; P_UFS_NR=128; P_DM_RA=128
      P_F2FS_RAM=2; P_MAX_CACHED=64
      C_DOWN0=15000; C_DOWN3=15000; C_DOWN7=12000
      C_HI0=85; C_HI3=80; C_HI7=80
      C_UPMIG="68 90 90"; C_DNMIG="60 80 80"
      C_IB_LIT=1228800; C_IB_BIG=1190400; C_IB_PRM=0; C_IB_MS=110
      C_UCLAMP_MIN=5
      G_IDLE=100; G_BUS=1
      N_LOWLAT=0; N_NOTSENT=262144
      ;;
    gaming)
      # Gaming v2.2.0 (Sustained FPS / Perf-per-Watt):
      # Tập trung tối ưu RAM vật lý, I/O không trễ & TCP ping thấp;
      # khi người dùng tự bật CPU_OPT/GPU_OPT cũng tránh đốt nhân X4 & bus DDR để hạn chế bóp nhiệt GPU 255 MHz!
      P_SWAP=40; P_VFS=100; P_DIRTY=30; P_DIRTY_BG=10; P_EXPIRE=500; P_WB=1000
      P_MINFREE=32768; P_WMSCALE=96; P_COMPACT=0; P_STAT=10; P_TTL=500
      P_SCHED="none"; P_UFS_RA=128; P_UFS_NR=256; P_DM_RA=128
      P_F2FS_RAM=1; P_MAX_CACHED=32
      C_DOWN0=10000; C_DOWN3=10000; C_DOWN7=8000
      C_HI0=85; C_HI3=85; C_HI7=90
      C_UPMIG="75 95 95"; C_DNMIG="65 85 85"
      C_IB_LIT=1113600; C_IB_BIG=1190400; C_IB_PRM=0; C_IB_MS=80
      C_UCLAMP_MIN=5
      G_IDLE=120; G_BUS=1
      N_LOWLAT=1; N_NOTSENT=131072
      ;;
    *) # balanced
      PROFILE="balanced"
      P_SWAP=80; P_VFS=80; P_DIRTY=20; P_DIRTY_BG=5; P_EXPIRE=300; P_WB=500
      P_MINFREE=24576; P_WMSCALE=64; P_COMPACT=10; P_STAT=5; P_TTL=1000
      P_SCHED="vkyber"; P_UFS_RA=256; P_UFS_NR=128; P_DM_RA=128
      P_F2FS_RAM=1; P_MAX_CACHED=48
      C_DOWN0=15000; C_DOWN3=15000; C_DOWN7=12000
      C_HI0=85; C_HI3=80; C_HI7=80
      C_UPMIG="68 90 90"; C_DNMIG="60 80 80"
      C_IB_LIT=1228800; C_IB_BIG=1190400; C_IB_PRM=0; C_IB_MS=100
      C_UCLAMP_MIN=5
      G_IDLE=120; G_BUS=1
      N_LOWLAT=1; N_NOTSENT=131072
      ;;
  esac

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

  if [ -e /sys/kernel/mm/lru_gen/enabled ]; then
    if [ "$MGLRU" = "1" ]; then
      write_node /sys/kernel/mm/lru_gen/enabled 7 || write_node /sys/kernel/mm/lru_gen/enabled y
      write_node /sys/kernel/mm/lru_gen/min_ttl_ms "$P_TTL"
    else
      write_node /sys/kernel/mm/lru_gen/enabled 0
      write_node /sys/kernel/mm/lru_gen/min_ttl_ms 0
    fi
  fi

  if [ -e /sys/kernel/mm/swap/vma_ra_enabled ]; then
    if [ "$VMA_RA_OFF" = "1" ]; then
      write_node /sys/kernel/mm/swap/vma_ra_enabled false
    else
      write_node /sys/kernel/mm/swap/vma_ra_enabled true
    fi
  fi

  write_node /sys/kernel/mm/transparent_hugepage/enabled madvise
  write_node /sys/kernel/mm/transparent_hugepage/defrag never

  # --- B. UFS 4.0 & F2FS STORAGE TUNING ---
  _target_sched="$P_SCHED"
  [ "$IO_SCHED" != "auto" ] && [ -n "$IO_SCHED" ] && _target_sched="$IO_SCHED"

  for _b in $_blks; do
    if ! write_sched "/sys/block/$_b/queue/scheduler" "$_target_sched"; then
      write_sched "/sys/block/$_b/queue/scheduler" kyber || write_sched "/sys/block/$_b/queue/scheduler" mq-deadline || true
    fi
    write_node "/sys/block/$_b/queue/read_ahead_kb" "$P_UFS_RA"
    write_node "/sys/block/$_b/queue/nr_requests" "$P_UFS_NR"
    write_node "/sys/block/$_b/queue/iostats" 0
    write_node "/sys/block/$_b/queue/add_random" 0
  done

  for _dm in /sys/block/dm-*; do
    [ -d "$_dm/queue" ] || continue
    write_node "$_dm/queue/read_ahead_kb" "$P_DM_RA"
    write_node "$_dm/queue/iostats" 0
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

  # --- C. SCHEDSTATS (LUÔN TẮT KHI TỐI ƯU — 0 ĐÁNH ĐỔI) & CPU WALT (TÙY CHỌN) ---
  write_node /proc/sys/kernel/sched_schedstats 0
  if [ "$CPU_OPT" = "1" ]; then
    write_walt_migrate "$C_UPMIG" "$C_DNMIG"

    if [ -n "$P_LITTLE" ] && [ -d "/sys/devices/system/cpu/cpufreq/$P_LITTLE/walt" ]; then
      write_node "/sys/devices/system/cpu/cpufreq/$P_LITTLE/walt/up_rate_limit_us" 0
      write_node "/sys/devices/system/cpu/cpufreq/$P_LITTLE/walt/down_rate_limit_us" "$C_DOWN0"
      write_node "/sys/devices/system/cpu/cpufreq/$P_LITTLE/walt/hispeed_load" "$C_HI0"
    fi
    if [ -n "$P_BIG" ] && [ -d "/sys/devices/system/cpu/cpufreq/$P_BIG/walt" ]; then
      write_node "/sys/devices/system/cpu/cpufreq/$P_BIG/walt/up_rate_limit_us" 0
      write_node "/sys/devices/system/cpu/cpufreq/$P_BIG/walt/down_rate_limit_us" "$C_DOWN3"
      write_node "/sys/devices/system/cpu/cpufreq/$P_BIG/walt/hispeed_load" "$C_HI3"
    fi
    if [ -n "$P_PRIME" ] && [ -d "/sys/devices/system/cpu/cpufreq/$P_PRIME/walt" ]; then
      write_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/walt/up_rate_limit_us" 0
      write_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/walt/down_rate_limit_us" "$C_DOWN7"
      write_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/walt/hispeed_load" "$C_HI7"
    fi

    if [ -e /proc/sys/walt/input_boost/input_boost_freq ]; then
      _f0=0; _fb=0; _fp=0; _b_idx=""; _p_idx=""
      [ -n "$P_LITTLE" ] && _f0="$(pick_closest_freq "$P_LITTLE" "$C_IB_LIT")"
      if [ -n "$P_BIG" ] && [ "$C_IB_BIG" -gt 0 ]; then
        _b_idx="${P_BIG#policy}"
        _fb="$(pick_closest_freq "$P_BIG" "$C_IB_BIG")"
      fi
      if [ -n "$P_PRIME" ] && [ "$C_IB_PRM" -gt 0 ]; then
        _p_idx="${P_PRIME#policy}"
        _fp="$(pick_closest_freq "$P_PRIME" "$C_IB_PRM")"
      fi
      _vec="$(build_input_boost_vec "$_f0" "$_b_idx" "$_fb" "$_p_idx" "$_fp")"
      write_node /proc/sys/walt/input_boost/input_boost_freq "$_vec"
      write_node /proc/sys/walt/input_boost/input_boost_ms "$C_IB_MS"
    fi

    if [ -n "$_topapp" ]; then
      write_node "$_topapp/cpu.uclamp.latency_sensitive" 1
      write_node "$_topapp/cpu.uclamp.min" "$C_UCLAMP_MIN"
    fi
  else
    restore_cpu_stock
  fi

  # --- D. GPU ADRENO KGSL ---
  if [ "$GPU_OPT" = "1" ] && [ -d /sys/class/kgsl/kgsl-3d0 ]; then
    write_node /sys/class/kgsl/kgsl-3d0/idle_timer "$G_IDLE"
    write_node /sys/class/kgsl/kgsl-3d0/bus_split "$G_BUS"
  else
    restore_gpu_stock
  fi

  # --- E. GIẢM ĐỘ TRỄ MẠNG TCP ---
  if [ "$NET_OPT" = "1" ]; then
    write_node /proc/sys/net/ipv4/tcp_slow_start_after_idle 0
    write_node /proc/sys/net/ipv4/tcp_fastopen 3
    write_node /proc/sys/net/ipv4/tcp_low_latency "$N_LOWLAT"
    write_node /proc/sys/net/ipv4/tcp_notsent_lowat "$N_NOTSENT"
    write_node /proc/sys/net/core/default_qdisc fq_codel || true
  else
    restore_net_stock
  fi

  # --- F. TỐC ĐỘ HOẠT ẢNH MƯỢT ---
  if [ "$ANIM_SCALE" = "stock" ]; then
    restore_anim_stock
  elif command -v settings >/dev/null 2>&1; then
    case "$ANIM_SCALE" in
      0.5|0.75|0.85|1.0)
        settings put global window_animation_scale "$ANIM_SCALE" >/dev/null 2>&1 || true
        settings put global transition_animation_scale "$ANIM_SCALE" >/dev/null 2>&1 || true
        settings put global animator_duration_scale "$ANIM_SCALE" >/dev/null 2>&1 || true
        ;;
    esac
  fi

  # --- G. ANDROID ACTIVITY MANAGER ---
  cmd device_config put activity_manager max_cached_processes "$P_MAX_CACHED" >/dev/null 2>&1 || true
  if [ "$PHANTOM_FIX" = "1" ]; then
    settings put global settings_enable_monitor_phantom_procs false >/dev/null 2>&1 || true
    cmd device_config put activity_manager max_phantom_processes 2147483647 >/dev/null 2>&1 || true
  else
    settings delete global settings_enable_monitor_phantom_procs >/dev/null 2>&1 || true
    cmd device_config delete activity_manager max_phantom_processes >/dev/null 2>&1 || true
  fi

  LAST_APPLY_TIME="$(now_str)"
  save_state
  [ "$_silent" = "0" ] && log_msg "Applied profile=$PROFILE (MGLRU=$MGLRU, CPU=$CPU_OPT, GPU=$GPU_OPT, NET=$NET_OPT, ANIM=$ANIM_SCALE, SCHED=$_target_sched)."
  [ "$_silent" = "0" ] && echo "OK=$(t "Đã áp dụng chế độ $PROFILE thành công." "Applied profile '$PROFILE' successfully." "已成功应用模式：$PROFILE。" "Профиль «$PROFILE» успешно применён.")"
  return 0
}

# =========================================================
# 3. CẬP NHẬT TỪNG TÙY CHỌN CẤU HÌNH (WHITELIST AN TOÀN)
# =========================================================
cmd_set_config() {
  load_config
  _k="$1"
  _v="$2"
  _reapply=1

  case "$_k" in
    PROFILE)
      case "$_v" in balanced|multitask|gaming|stock) PROFILE="$_v" ;; *) echo "ERROR=Invalid PROFILE"; return 1 ;; esac ;;
    LANG_UI)
      case "$_v" in auto|vi|en|zh|ru) LANG_UI="$_v"; _reapply=0 ;; *) echo "ERROR=Invalid LANG_UI"; return 1 ;; esac ;;
    MGLRU)
      case "$_v" in 0|1) MGLRU="$_v" ;; *) echo "ERROR=MGLRU phải là 0 hoặc 1"; return 1 ;; esac ;;
    VMA_RA_OFF)
      case "$_v" in 0|1) VMA_RA_OFF="$_v" ;; *) echo "ERROR=VMA_RA_OFF phải là 0 hoặc 1"; return 1 ;; esac ;;
    PHANTOM_FIX)
      case "$_v" in 0|1) PHANTOM_FIX="$_v" ;; *) echo "ERROR=PHANTOM_FIX phải là 0 hoặc 1"; return 1 ;; esac ;;
    IO_SCHED)
      case "$_v" in auto|vkyber|kyber|mq-deadline|bfq|none) IO_SCHED="$_v" ;; *) echo "ERROR=IO_SCHED không hợp lệ"; return 1 ;; esac ;;
    CPU_OPT)
      case "$_v" in 0|1) CPU_OPT="$_v" ;; *) echo "ERROR=CPU_OPT phải là 0 hoặc 1"; return 1 ;; esac ;;
    GPU_OPT)
      case "$_v" in 0|1) GPU_OPT="$_v" ;; *) echo "ERROR=GPU_OPT phải là 0 hoặc 1"; return 1 ;; esac ;;
    NET_OPT)
      case "$_v" in 0|1) NET_OPT="$_v" ;; *) echo "ERROR=NET_OPT phải là 0 hoặc 1"; return 1 ;; esac ;;
    ANIM_SCALE)
      case "$_v" in stock|0.5|0.75|0.85|1.0) ANIM_SCALE="$_v" ;; *) echo "ERROR=ANIM_SCALE không hợp lệ"; return 1 ;; esac ;;
    ZRAM_CUSTOM)
      case "$_v" in 0|1) ZRAM_CUSTOM="$_v"; _reapply=0 ;; *) echo "ERROR=ZRAM_CUSTOM phải là 0 hoặc 1"; return 1 ;; esac ;;
    ZRAM_SIZE_GB)
      case "$_v" in 4|6|8|10|12|16) ZRAM_SIZE_GB="$_v"; _reapply=0 ;; *) echo "ERROR=Dung lượng ZRAM phải là 4, 6, 8, 10, 12 hoặc 16 GB"; return 1 ;; esac ;;
    ZRAM_ALGO)
      case "$_v" in lz4|zstd|lzo-rle|lzo) ZRAM_ALGO="$_v"; _reapply=0 ;; *) echo "ERROR=Thuật toán ZRAM không hợp lệ"; return 1 ;; esac ;;
    *)
      echo "ERROR=Khóa cấu hình không được hỗ trợ: $_k"
      return 1
      ;;
  esac

  save_config
  if [ "$_reapply" = "1" ]; then
    cmd_apply
  else
    log_msg "Đã lưu cấu hình $_k=$_v"
    echo "OK=Đã lưu $_k=$_v"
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

  sync
  write_node /proc/sys/vm/drop_caches 3
  write_node /proc/sys/vm/compact_memory 1

  _recomp_ok=0
  if [ -w /sys/block/zram0/recompress ]; then
    write_node /sys/block/zram0/recompress "type=huge" && _recomp_ok=1
    write_node /sys/block/zram0/recompress "type=idle" || true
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

  if command -v pm >/dev/null 2>&1; then
    pm trim-caches 999999999999 >/dev/null 2>&1 || true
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
  log_msg "Safe cache & crash log clean: freed ~${_freed_mb} MB (${_ext_dirs} ext cache dirs, ${_log_files} crash/log files)."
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
# 8. ART CLEANUP & BIÊN DỊCH ỨNG DỤNG ART CÓ TIẾN ĐỘ NỀN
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

write_art_state() {
  ensure_dirs
  cat <<EOF > "$ART_STATE_FILE" 2>/dev/null
ART_STATE=$1
ART_MODE=$2
ART_CUR=$3
ART_TOTAL=$4
ART_OK=$5
ART_PKG=$6
EOF
}

art_is_running() {
  [ -f "$ART_PID_FILE" ] || return 1
  _pid="$(cat "$ART_PID_FILE" 2>/dev/null | tr -d ' \n\r')"
  case "$_pid" in ''|*[!0-9]*) return 1 ;; esac
  kill -0 "$_pid" 2>/dev/null
}

cmd_art_compile_start() {
  load_config
  _mode="$1"
  case "$_mode" in
    speed-profile|speed|reset) ;;
    *) echo "ERROR=ART mode must be speed-profile, speed or reset"; return 1 ;;
  esac
  if ! command -v cmd >/dev/null 2>&1 || ! command -v pm >/dev/null 2>&1; then
    echo "ERROR=$(t 'Không tìm thấy lệnh cmd/pm trên hệ thống.' 'cmd/pm binary not found.' '未找到系统 cmd/pm 命令。' 'Команды cmd/pm не найдены в системе.')"
    return 1
  fi
  if art_is_running; then
    echo "WARN=$(t 'Tiến trình ART đang chạy rồi.' 'An ART job is already running.' 'ART 任务正在运行中。' 'Задача ART уже выполняется.')"
    return 0
  fi
  ensure_dirs
  write_art_state running "$_mode" 0 0 0 "..."
  nohup sh "$0" _art_worker "$_mode" </dev/null >/dev/null 2>&1 &
  if [ "$_mode" = "reset" ]; then
    echo "OK=$(t 'Đã khởi chạy xóa biên dịch ART cho các ứng dụng người dùng!' 'Started clearing ART compilation for installed user apps!' '已启动清除用户应用 ART 编译任务！' 'Запущено удаление компиляции ART для пользовательских приложений!')"
  else
    echo "OK=$(t "Đã khởi chạy biên dịch ART (${_mode}) cho các ứng dụng đã cài!" "Started ART compilation (${_mode}) for installed user apps!" "已启动用户应用 ART 编译（${_mode}）！" "Запущена компиляция ART (${_mode}) для пользовательских приложений!")"
  fi
}

cmd_art_worker() {
  load_config
  _mode="$1"
  ensure_dirs
  echo "$$" > "$ART_PID_FILE"
  trap 'write_art_state stopped "'"$_mode"'" "${_cur:-0}" "${_tot:-0}" "${_ok:-0}" "$(t "Đã dừng bởi người dùng" "Stopped by user" "用户已停止" "Остановлено пользователем")"; rm -f "'"$ART_PID_FILE"'"; exit 0' INT TERM

  _pkgs="$(pm list packages -3 2>/dev/null | sed 's/^package://g' | tr -d '\r')"
  _tot=0
  for _p in $_pkgs; do [ -n "$_p" ] && _tot=$((_tot + 1)); done

  if [ "$_tot" -eq 0 ]; then
    write_art_state done "$_mode" 0 0 0 "$(t 'Không tìm thấy ứng dụng người dùng' 'No user apps found' '未找到用户应用' 'Пользовательские приложения не найдены')"
    rm -f "$ART_PID_FILE"
    return 0
  fi

  _before_kb=0
  if [ "$_mode" = "reset" ]; then
    _before_kb="$(df -k /data 2>/dev/null | awk 'NR==2 {print $4}')"
    case "$_before_kb" in ''|*[!0-9]*) _before_kb=0 ;; esac
    log_msg "Bắt đầu xóa biên dịch ART (delete-dexopt/--reset) cho $_tot ứng dụng người dùng..."
  else
    log_msg "Bắt đầu biên dịch ART ($_mode) cho $_tot ứng dụng người dùng..."
  fi

  _cur=0; _ok=0
  for _p in $_pkgs; do
    [ -n "$_p" ] || continue
    _cur=$((_cur + 1))
    write_art_state running "$_mode" "$_cur" "$_tot" "$_ok" "$_p"
    if [ "$_mode" = "reset" ]; then
      if pm delete-dexopt "$_p" >/dev/null 2>&1 || cmd package compile --reset "$_p" >/dev/null 2>&1; then
        _ok=$((_ok + 1))
      fi
    else
      if cmd package compile -m "$_mode" "$_p" >/dev/null 2>&1; then
        _ok=$((_ok + 1))
      fi
    fi
  done

  if [ "$_mode" = "reset" ]; then
    pm art cleanup >/dev/null 2>&1 || true
    _after_kb="$(df -k /data 2>/dev/null | awk 'NR==2 {print $4}')"
    case "$_after_kb" in ''|*[!0-9]*) _after_kb=0 ;; esac
    _freed_txt=""
    if [ "$_before_kb" -gt 0 ] && [ "$_after_kb" -gt "$_before_kb" ]; then
      _freed_mb=$(( (_after_kb - _before_kb) / 1024 ))
      if [ "$_freed_mb" -ge 1024 ]; then
        _fgb=$((_freed_mb / 1024))
        _fdec=$(( (_freed_mb % 1024) * 10 / 1024 ))
        _freed_txt=" · +${_fgb}.${_fdec} GB"
      elif [ "$_freed_mb" -gt 0 ]; then
        _freed_txt=" · +${_freed_mb} MB"
      fi
    fi
    _done_msg="$(t "Đã xóa ${_ok}/${_tot} app${_freed_txt}" "Cleared ${_ok}/${_tot} apps${_freed_txt}" "已清除 ${_ok}/${_tot} 个应用${_freed_txt}" "Очищено ${_ok}/${_tot} прилож.${_freed_txt}")"
    write_art_state done "$_mode" "$_tot" "$_tot" "$_ok" "$_done_msg"
    rm -f "$ART_PID_FILE"
    log_msg "Hoàn tất xóa biên dịch ART: ${_ok}/${_tot} ứng dụng${_freed_txt}."
  else
    _done_msg="$(t "Hoàn tất ${_ok}/${_tot} ứng dụng" "Completed ${_ok}/${_tot} apps" "已完成 ${_ok}/${_tot} 个应用" "Завершено ${_ok}/${_tot} прилож.")"
    write_art_state done "$_mode" "$_tot" "$_tot" "$_ok" "$_done_msg"
    rm -f "$ART_PID_FILE"
    log_msg "Hoàn tất biên dịch ART ($_mode): thành công $_ok/$_tot ứng dụng."
  fi
}

cmd_art_compile_stop() {
  load_config
  if art_is_running; then
    _pid="$(cat "$ART_PID_FILE" 2>/dev/null | tr -d ' \n\r')"
    _cur_mode=""
    [ -f "$ART_STATE_FILE" ] && _cur_mode="$(grep '^ART_MODE=' "$ART_STATE_FILE" 2>/dev/null | head -n 1 | cut -d= -f2)"
    kill "$_pid" 2>/dev/null || true
    rm -f "$ART_PID_FILE"
    write_art_state stopped "${_cur_mode}" 0 0 0 ""
    log_msg "Stopped ART job (${_cur_mode:-compile})."
    echo "OK=$(t 'Đã dừng tiến trình ART.' 'Stopped ART job.' '已停止 ART 任务。' 'Задача ART остановлена.')"
  else
    rm -f "$ART_PID_FILE"
    echo "OK=$(t 'Không có tiến trình ART nào đang chạy.' 'No ART job is currently running.' '当前没有运行中的 ART 任务。' 'Нет активной задачи ART.')"
  fi
}

cmd_art_list() {
  if ! command -v pm >/dev/null 2>&1; then
    echo "TOTAL_APPS=0"
    echo "TOTAL_KB=0"
    return 0
  fi

  ensure_dirs
  _tmp_dir="$DATA_DIR"
  [ -w "$_tmp_dir" ] || _tmp_dir="/tmp"
  _f_pkgs="${_tmp_dir}/.art_pkgs.$$"
  _f_dump="${_tmp_dir}/.art_dump.$$"
  _f_out="${_tmp_dir}/.art_out.$$"
  rm -f "$_f_pkgs" "$_f_dump" "$_f_out" 2>/dev/null || true

  # Thu thập toàn bộ app người dùng (-3) kèm thư mục APK (xử lý an toàn dấu == trong /data/app/~~...==/)
  pm list packages -3 -f 2>/dev/null | tr -d '\r' | while IFS= read -r _line; do
    case "$_line" in
      package:*=*)
        _raw="${_line#package:}"
        _pkg="${_raw##*=}"
        _apk="${_raw%=*}"
        _dir="${_apk%/*}"
        [ -n "$_pkg" ] && [ -n "$_dir" ] && printf '%s|%s\n' "$_pkg" "$_dir"
        ;;
    esac
  done > "$_f_pkgs"

  if [ ! -s "$_f_pkgs" ]; then
    rm -f "$_f_pkgs" "$_f_dump" "$_f_out" 2>/dev/null || true
    echo "TOTAL_USER_APPS=0"
    echo "TOTAL_APPS=0"
    echo "TOTAL_UNCOMPILED=0"
    echo "TOTAL_KB=0"
    return 0
  fi

  _tot_user_apps="$(wc -l < "$_f_pkgs" 2>/dev/null | tr -d ' \r\n')"
  case "$_tot_user_apps" in ''|*[!0-9]*) _tot_user_apps=0 ;; esac

  # Đọc trạng thái dexopt 1 lần duy nhất (~0.1–0.3s cho toàn bộ app)
  dumpsys package dexopt 2>/dev/null > "$_f_dump"
  if [ ! -s "$_f_dump" ]; then
    pm art dump 2>/dev/null > "$_f_dump" || true
  fi

  _used_dump=0
  if [ -s "$_f_dump" ]; then
    _used_dump=1
    awk -F'|' '
      function trim(s) { gsub(/\r/, "", s); sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
      function rank_of(st) {
        if (st == "everything") return 6
        if (st == "everything-profile") return 5
        if (st == "speed") return 4
        if (st == "speed-profile") return 3
        if (st == "space") return 2
        if (st == "space-profile") return 2
        if (st == "quicken") return 1
        return 0
      }
      function extract_tag(line, key,   p, rest, q) {
        p = index(line, "[" key "=")
        if (p == 0) return ""
        rest = substr(line, p + length(key) + 2)
        q = index(rest, "]")
        if (q == 0) return ""
        return substr(rest, 1, q - 1)
      }
      NR == FNR {
        if ($1 != "" && $2 != "") dirs[$1] = $2
        next
      }
      {
        s = trim($0)
        if (substr(s, 1, 1) == "[" && substr(s, length(s), 1) == "]" && index(s, " ") == 0) {
          cand = substr(s, 2, length(s) - 2)
          if (cand in dirs) {
            cur = cand
          } else {
            cur = ""
          }
          next
        }
        if (cur != "" && index(s, "[status=") > 0) {
          st = extract_tag(s, "status")
          rk = rank_of(st)
          if (rk > 0) {
            rs = extract_tag(s, "reason")
            if (!(cur in best_rk) || rk > best_rk[cur]) {
              best_rk[cur] = rk
              best_st[cur] = st
              best_rs[cur] = rs
            }
          }
        }
      }
      END {
        for (p in best_st) {
          printf "%s|%s|%s|%s\n", p, best_st[p], best_rs[p], dirs[p]
        }
      }
    ' "$_f_pkgs" "$_f_dump" > "$_f_out"
  fi

  _tot_apps=0
  _tot_kb=0
  _f_res="${_tmp_dir}/.art_res.$$"
  rm -f "$_f_res" 2>/dev/null || true

  if [ "$_used_dump" = "1" ] && [ -s "$_f_out" ]; then
    while IFS='|' read -r _p _st _rs _d; do
      [ -n "$_p" ] || continue
      _kb=0
      if [ -d "$_d/oat" ]; then
        _kb="$(du -sk "$_d/oat" 2>/dev/null | awk 'NR==1 {print $1}')"
        case "$_kb" in ''|*[!0-9]*) _kb=0 ;; esac
      fi
      _tot_apps=$((_tot_apps + 1))
      _tot_kb=$((_tot_kb + _kb))
      printf '%s|%s|%s|%s\n' "$_p" "$_st" "$_rs" "$_kb" >> "$_f_res"
    done < "$_f_out"
  elif [ "$_used_dump" = "0" ]; then
    # Dự phòng nếu ROM không cho đọc dumpsys package dexopt: kiểm tra thư mục oat >= 512 KB
    while IFS='|' read -r _p _d; do
      [ -n "$_p" ] && [ -d "$_d/oat" ] || continue
      _kb="$(du -sk "$_d/oat" 2>/dev/null | awk 'NR==1 {print $1}')"
      case "$_kb" in ''|*[!0-9]*) _kb=0 ;; esac
      if [ "$_kb" -ge 512 ]; then
        _tot_apps=$((_tot_apps + 1))
        _tot_kb=$((_tot_kb + _kb))
        printf '%s|compiled|oat|%s\n' "$_p" "$_kb" >> "$_f_res"
      fi
    done < "$_f_pkgs"
  fi

  _tot_uncompiled=$((_tot_user_apps - _tot_apps))
  [ "$_tot_uncompiled" -lt 0 ] && _tot_uncompiled=0

  echo "TOTAL_USER_APPS=$_tot_user_apps"
  echo "TOTAL_APPS=$_tot_apps"
  echo "TOTAL_UNCOMPILED=$_tot_uncompiled"
  echo "TOTAL_KB=$_tot_kb"
  if [ -s "$_f_res" ]; then
    sort -t'|' -k4,4nr "$_f_res" 2>/dev/null | while IFS= read -r _row; do
      printf 'APP=%s\n' "$_row"
    done
  fi

  rm -f "$_f_pkgs" "$_f_dump" "$_f_out" "$_f_res" 2>/dev/null || true
}

cmd_art_reset_pkg() {
  load_config
  _pkg="$1"
  case "$_pkg" in
    ''|*[!A-Za-z0-9_.]*)
      echo "ERROR=Invalid package name"
      return 1
      ;;
  esac

  if ! command -v pm >/dev/null 2>&1; then
    echo "ERROR=$(t 'Không tìm thấy lệnh pm trên hệ thống.' 'pm binary not found.' '未找到系统 pm 命令。' 'Команда pm не найдена.')"
    return 1
  fi
  if art_is_running; then
    echo "WARN=$(t 'Tiến trình ART hàng loạt đang chạy, hãy chờ xong hoặc bấm Dừng trước.' 'A bulk ART job is currently running; please wait or stop it first.' '批量 ART 任务正在运行，请先等待或停止。' 'Выполняется пакетная задача ART; подождите или остановите её.')"
    return 0
  fi

  _line="$(pm list packages -3 -f "$_pkg" 2>/dev/null | awk -v p="$_pkg" '{
    s=$0; gsub(/\r/,"",s);
    idx=length(s)-length(p);
    if (idx > 0 && substr(s, idx) == "=" p) { print s; exit }
  }')"
  if [ -z "$_line" ]; then
    echo "ERROR=$(t "Không tìm thấy ứng dụng người dùng: ${_pkg}" "User app not found: ${_pkg}" "未找到用户应用：${_pkg}" "Пользовательское приложение не найдено: ${_pkg}")"
    return 1
  fi

  _raw="${_line#package:}"
  _apk="${_raw%=*}"
  _dir="${_apk%/*}"

  _before_kb=0
  if [ -d "$_dir/oat" ]; then
    _before_kb="$(du -sk "$_dir/oat" 2>/dev/null | awk 'NR==1 {print $1}')"
    case "$_before_kb" in ''|*[!0-9]*) _before_kb=0 ;; esac
  fi

  if pm delete-dexopt "$_pkg" >/dev/null 2>&1 || cmd package compile --reset "$_pkg" >/dev/null 2>&1; then
    _after_kb=0
    if [ -d "$_dir/oat" ]; then
      _after_kb="$(du -sk "$_dir/oat" 2>/dev/null | awk 'NR==1 {print $1}')"
      case "$_after_kb" in ''|*[!0-9]*) _after_kb=0 ;; esac
    fi
    _freed_kb=$((_before_kb - _after_kb))
    [ "$_freed_kb" -lt 0 ] && _freed_kb=0
    _freed_txt=""
    if [ "$_freed_kb" -ge 1048576 ]; then
      _fgb=$((_freed_kb / 1048576))
      _fdec=$(( (_freed_kb % 1048576) * 10 / 1048576 ))
      _freed_txt=" (+${_fgb}.${_fdec} GB)"
    elif [ "$_freed_kb" -ge 1024 ]; then
      _freed_txt=" (+$((_freed_kb / 1024)) MB)"
    elif [ "$_freed_kb" -gt 0 ]; then
      _freed_txt=" (+${_freed_kb} KB)"
    fi
    log_msg "Cleared ART compilation for ${_pkg}${_freed_txt}."
    echo "OK=$(t "Đã xóa biên dịch ART cho ${_pkg}${_freed_txt}." "Cleared ART compilation for ${_pkg}${_freed_txt}." "已清除 ${_pkg} 的 ART 编译${_freed_txt}。" "Компиляция ART очищена для ${_pkg}${_freed_txt}.")"
    return 0
  fi

  echo "ERROR=$(t "Không thể xóa biên dịch ART cho ${_pkg}." "Failed to clear ART compilation for ${_pkg}." "无法清除 ${_pkg} 的 ART 编译。" "Не удалось очистить компиляцию ART для ${_pkg}.")"
  return 1
}

# =========================================================
# 9. TỐI ƯU NHANH TOÀN DIỆN (ACTION.SH & WEBUI)
# =========================================================
cmd_quick_all() {
  load_config
  echo "============================================"
  echo "  RAM & Storage Optimizer v${MOD_VER} (@huyzxr)"
  echo "  $(t 'Chế độ' 'Profile' '当前模式' 'Профиль'): ${PROFILE} · CPU=${CPU_OPT} GPU=${GPU_OPT} NET=${NET_OPT}"
  echo "============================================"
  echo "[1/4] $(t "Đồng bộ cấu hình Kernel (${PROFILE})..." "Syncing kernel tweaks (${PROFILE})..." "同步内核优化参数（${PROFILE}）..." "Синхронизация параметров ядра (${PROFILE})...")"
  cmd_apply --silent
  echo "  -> $(t 'Đã đồng bộ RAM, MGLRU, UFS/F2FS, CPU WALT, GPU, TCP.' 'Synced RAM, MGLRU, UFS/F2FS, CPU WALT, GPU, TCP.' '已同步 RAM、MGLRU、UFS/F2FS、CPU WALT、GPU 与 TCP。' 'Синхронизированы RAM, MGLRU, UFS/F2FS, CPU WALT, GPU и TCP.')"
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
  load_config
  read_meminfo
  read_zram_mm
  detect_cpu_policies
  _topapp="$(detect_topapp_dir)"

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

  # CPU WALT & GPU & TCP & Anim telemetry
  _cpu_gov="$( [ -n "$P_LITTLE" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_LITTLE/scaling_governor" || echo '' )"
  _p0_down="$( [ -n "$P_LITTLE" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_LITTLE/walt/down_rate_limit_us" || echo '' )"
  _p3_down="$( [ -n "$P_BIG" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_BIG/walt/down_rate_limit_us" || echo '' )"
  _p7_down="$( [ -n "$P_PRIME" ] && read_node "/sys/devices/system/cpu/cpufreq/$P_PRIME/walt/down_rate_limit_us" || echo '' )"
  _walt_up="$(read_node /proc/sys/walt/sched_upmigrate || echo '')"
  _walt_dn="$(read_node /proc/sys/walt/sched_downmigrate || echo '')"
  _ib_freq="$(read_node /proc/sys/walt/input_boost/input_boost_freq || echo '')"
  _ib_ms="$(read_node /proc/sys/walt/input_boost/input_boost_ms || echo '')"
  _sstats="$(read_node /proc/sys/kernel/sched_schedstats || echo '')"
  _uc_min="$( [ -n "$_topapp" ] && read_node "$_topapp/cpu.uclamp.min" || echo 'N/A' )"
  _uc_ls="$( [ -n "$_topapp" ] && read_node "$_topapp/cpu.uclamp.latency_sensitive" || echo 'N/A' )"

  _gpu_gov="$(read_node /sys/class/kgsl/kgsl-3d0/devfreq/governor || echo '')"
  _gpu_idle="$(read_node /sys/class/kgsl/kgsl-3d0/idle_timer || echo '')"
  _gpu_bus="$(read_node /sys/class/kgsl/kgsl-3d0/bus_split || echo '')"
  _gpu_cur="$(hz_to_mhz "$(read_node /sys/class/kgsl/kgsl-3d0/devfreq/cur_freq || echo 0)")"
  _gpu_max="$(hz_to_mhz "$(read_node /sys/class/kgsl/kgsl-3d0/devfreq/max_freq || echo 0)")"
  _gpu_avail="$(read_node /sys/class/kgsl/kgsl-3d0/devfreq/available_frequencies || echo '')"
  _gpu_hwmax=0
  for _gf in $_gpu_avail; do
    _gm="$(hz_to_mhz "$_gf")"
    [ "$_gm" -gt "$_gpu_hwmax" ] && _gpu_hwmax="$_gm"
  done
  _gpu_tlvl="$(read_node /sys/class/kgsl/kgsl-3d0/thermal_pwrlevel || echo '')"

  # Thermal & CPU cap telemetry (giúp phát hiện bóp xung nhiệt trực tiếp)
  _bat_temp="$(read_node /sys/class/power_supply/battery/temp || echo 0)"
  _cpu_temp_max=0
  _shell_temp=0
  for _tz in /sys/class/thermal/thermal_zone*; do
    [ -r "$_tz/type" ] && [ -r "$_tz/temp" ] || continue
    _tt="$(cat "$_tz/type" 2>/dev/null)"
    case "$_tt" in
      cpuss-*|cpu-1-*)
        _tv="$(cat "$_tz/temp" 2>/dev/null)"
        case "$_tv" in ''|*[!0-9]*) continue ;; esac
        [ "$_tv" -gt "$_cpu_temp_max" ] && _cpu_temp_max="$_tv"
        ;;
      tz_shell|shell_back|skin-msm-therm)
        _tv="$(cat "$_tz/temp" 2>/dev/null)"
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

  _net_slow="$(read_node /proc/sys/net/ipv4/tcp_slow_start_after_idle || echo '')"
  _net_tfo="$(read_node /proc/sys/net/ipv4/tcp_fastopen || echo '')"
  _net_lowlat="$(read_node /proc/sys/net/ipv4/tcp_low_latency || echo '')"
  _net_notsent="$(read_node /proc/sys/net/ipv4/tcp_notsent_lowat || echo '')"
  _net_qdisc="$(read_node /proc/sys/net/core/default_qdisc || echo '')"
  _net_cc="$(read_node /proc/sys/net/ipv4/tcp_congestion_control || echo '')"

  _anim_win="$(get_setting_or_default global window_animation_scale 1.0)"
  _anim_trans="$(get_setting_or_default global transition_animation_scale 1.0)"
  _anim_dur="$(get_setting_or_default global animator_duration_scale 1.0)"

  # ART compile background state
  ART_STATE="idle"; ART_MODE=""; ART_CUR=0; ART_TOTAL=0; ART_OK=0; ART_PKG=""
  if [ -f "$ART_STATE_FILE" ]; then
    while IFS='=' read -r _k _v; do
      case "$_k" in
        ART_STATE) ART_STATE="$_v" ;;
        ART_MODE) ART_MODE="$_v" ;;
        ART_CUR) ART_CUR="$_v" ;;
        ART_TOTAL) ART_TOTAL="$_v" ;;
        ART_OK) ART_OK="$_v" ;;
        ART_PKG) ART_PKG="$_v" ;;
      esac
    done < "$ART_STATE_FILE"
    if [ "$ART_STATE" = "running" ] && ! art_is_running; then
      ART_STATE="idle"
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
CPU_GOV=$_cpu_gov
CPU_P0_DOWN_US=$_p0_down
CPU_P3_DOWN_US=$_p3_down
CPU_P7_DOWN_US=$_p7_down
CPU_UPMIGRATE=$_walt_up
CPU_DOWNMIGRATE=$_walt_dn
CPU_INPUT_BOOST=$_ib_freq
CPU_INPUT_MS=$_ib_ms
SCHED_STATS=$_sstats
UCLAMP_TOP_MIN=$_uc_min
UCLAMP_TOP_LS=$_uc_ls
GPU_GOV=$_gpu_gov
GPU_IDLE_TIMER=$_gpu_idle
GPU_BUS_SPLIT=$_gpu_bus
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
NET_SLOW_START=$_net_slow
NET_TFO=$_net_tfo
NET_LOW_LAT=$_net_lowlat
NET_NOTSENT=$_net_notsent
NET_QDISC=$_net_qdisc
NET_CC=$_net_cc
ANIM_WIN=$_anim_win
ANIM_TRANS=$_anim_trans
ANIM_DUR=$_anim_dur
ART_STATE=$ART_STATE
ART_MODE=$ART_MODE
ART_CUR=$ART_CUR
ART_TOTAL=$ART_TOTAL
ART_OK=$ART_OK
ART_PKG=$ART_PKG
CFG_PROFILE=$PROFILE
CFG_LANG_UI=$LANG_UI
SYS_LANG=$(detect_sys_lang)
CFG_MGLRU=$MGLRU
CFG_VMA_RA_OFF=$VMA_RA_OFF
CFG_PHANTOM_FIX=$PHANTOM_FIX
CFG_IO_SCHED=$IO_SCHED
CFG_CPU_OPT=$CPU_OPT
CFG_GPU_OPT=$GPU_OPT
CFG_NET_OPT=$NET_OPT
CFG_ANIM_SCALE=$ANIM_SCALE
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
  status)            cmd_status ;;
  snapshot)          cmd_snapshot ;;
  apply)             shift; cmd_apply "$@" ;;
  set_config)        shift; cmd_set_config "$1" "$2" ;;
  apply_zram_boot)   cmd_apply_zram boot ;;
  apply_zram)        cmd_apply_zram manual ;;
  boost_ram)         cmd_boost_ram ;;
  clean_cache)       cmd_clean_cache ;;
  trim_f2fs)         cmd_trim_f2fs ;;
  art_cleanup)       cmd_art_cleanup ;;
  art_compile_start) shift; cmd_art_compile_start "$1" ;;
  art_reset_start)   cmd_art_compile_start reset ;;
  art_compile_stop)  cmd_art_compile_stop ;;
  art_list)          cmd_art_list ;;
  art_reset_pkg)     shift; cmd_art_reset_pkg "$1" ;;
  _art_worker)       shift; cmd_art_worker "$1" ;;
  quick_all)         cmd_quick_all ;;
  get_log)           cmd_get_log ;;
  clear_log)         cmd_clear_log ;;
  *)
    echo "Usage: $0 {status|snapshot|apply [profile]|set_config <k> <v>|apply_zram|boost_ram|clean_cache|trim_f2fs|art_cleanup|art_compile_start <mode>|art_compile_stop|quick_all|get_log|clear_log}"
    exit 1
    ;;
esac
