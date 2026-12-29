#!/usr/bin/env sh
# build.sh — Đóng gói file flashable ZIP từ thư mục module/ (@huyzxr)
set -eu

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
MOD_DIR="$ROOT_DIR/module"
VER="$(grep '^version=' "$MOD_DIR/module.prop" | head -n 1 | cut -d= -f2)"
OUT_DIR="$ROOT_DIR/dist"
OUT_ZIP="$OUT_DIR/RAM_Storage_Optimizer_v${VER}_huyzxr.zip"

fail() { echo "Lỗi: $1" >&2; exit 1; }

# Số phiên bản phải khớp ở mọi nơi, và script không được có lỗi cú pháp
grep -q "^MOD_VER=\"$VER\"\$" "$MOD_DIR/bin/ramopt.sh" || fail "MOD_VER trong bin/ramopt.sh khác $VER"
grep -q "id=\"verPill\" class=\"ver-pill\">v$VER<" "$MOD_DIR/webroot/index.html" || fail "phiên bản trong webroot/index.html khác $VER"
grep -q "MOD_VER=$VER\"" "$ROOT_DIR/docs/webui-preview.html" || fail "phiên bản trong docs/webui-preview.html khác $VER"
for f in customize.sh service.sh action.sh uninstall.sh bin/ramopt.sh; do
  sh -n "$MOD_DIR/$f" || fail "cú pháp $f"
done

mkdir -p "$OUT_DIR"
rm -f "$OUT_ZIP"

chmod 0755 "$MOD_DIR/META-INF/com/google/android/update-binary" \
           "$MOD_DIR/customize.sh" "$MOD_DIR/service.sh" \
           "$MOD_DIR/action.sh" "$MOD_DIR/uninstall.sh" \
           "$MOD_DIR/bin/ramopt.sh"

(cd "$MOD_DIR" && zip -r9 "$OUT_ZIP" META-INF module.prop customize.sh service.sh action.sh uninstall.sh bin webroot)

echo "Built: $OUT_ZIP"
sha256sum "$OUT_ZIP" 2>/dev/null || true
