#!/usr/bin/env bash
set -euo pipefail

SRC_DRESS="/root/raphael-oneui9/work/fs/system/system/priv-app/DressRoom"
DST_DRESS="/root/raphael-oneui9/work/stage/system/system/priv-app/DressRoom"
SYS="/root/raphael-oneui9/work/stage/system/system"
BAK="/root/raphael-oneui9/work/b16_bak"

echo "=== 1. Check existing sf color props across system/system_ext/product ==="
grep -rnE 'color_mode|color_saturation|use_color_management|has_wide_color_display|native_mode' \
  /root/raphael-oneui9/work/stage/system/system/build.prop \
  /root/raphael-oneui9/work/stage/product/etc/build.prop \
  /root/raphael-oneui9/work/stage/system_ext/etc/build.prop 2>/dev/null || true

echo "=== 2. Restore DressRoom (Wallpaper and style) ==="
rm -rf "$DST_DRESS"
mkdir -p "$DST_DRESS"
cp -a "$SRC_DRESS/DressRoom.apk" "$DST_DRESS/DressRoom.apk"
chown -R 0:0 "$DST_DRESS"
chmod 0755 "$DST_DRESS"
chmod 0644 "$DST_DRESS/DressRoom.apk"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$DST_DRESS" "$DST_DRESS/DressRoom.apk"
ls -lh "$DST_DRESS/DressRoom.apk"
getfattr -n security.selinux "$DST_DRESS" "$DST_DRESS/DressRoom.apk"

echo "=== 3. Check DressRoom APK libs ==="
unzip -l "$DST_DRESS/DressRoom.apk" | grep 'lib/' || echo "NO_NATIVE_LIBS"

echo "=== 4. Add vibrant AMOLED display color calibration props to build.prop ==="
BP="$SYS/build.prop"
sed -i '/^persist\.sys\.sf\.color_mode=/d; /^persist\.sys\.sf\.color_saturation=/d; /^persist\.sys\.sf\.native_mode=/d; /^ro\.surface_flinger\.use_color_management=/d' "$BP"
cat >> "$BP" <<'EOF'

# Raphael EA8076 vibrant OLED color calibration
persist.sys.sf.color_mode=0
persist.sys.sf.native_mode=2
persist.sys.sf.color_saturation=1.18
EOF
chown 0:0 "$BP"
chmod --reference="$BAK/build.prop.bak" "$BP"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$BP"
tail -n 10 "$BP"

echo "PATCH_DRESSROOM_AND_COLOR=OK"
