#!/system/bin/sh
# action.sh — Nút Action: tối ưu nhanh một chạm (@huyzxr)

ENGINE="${0%/*}/bin/ramopt.sh"
if [ ! -f "$ENGINE" ]; then
  echo "[!] $ENGINE ?"
  exit 1
fi
[ -x "$ENGINE" ] || chmod 0755 "$ENGINE" 2>/dev/null
"$ENGINE" quick_all
