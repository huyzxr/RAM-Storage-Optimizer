#!/system/bin/sh
# action.sh — Nút Action tối ưu nhanh 1 chạm (@huyzxr)

MODDIR="${0%/*}"
ENGINE="$MODDIR/bin/ramopt.sh"

[ -x "$ENGINE" ] || chmod 0755 "$ENGINE" 2>/dev/null

if [ ! -f "$ENGINE" ]; then
  echo "[!] Không tìm thấy $ENGINE"
  exit 1
fi

"$ENGINE" quick_all
