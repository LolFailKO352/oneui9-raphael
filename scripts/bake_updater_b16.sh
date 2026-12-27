#!/usr/bin/env bash
set -euo pipefail

STAGE_SYS="/root/raphael-oneui9/work/stage/system/system"
APK_SRC="/mnt/c/Users/Deeemon/raphael-oneui9/out/OneUI9Updater.apk"
APP_DIR="$STAGE_SYS/app/OneUI9Updater"
BP="$STAGE_SYS/build.prop"

test -f "$APK_SRC"

echo "=== 1. Install OneUI9Updater.apk into /system/app/OneUI9Updater/ ==="
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR"
cp -f "$APK_SRC" "$APP_DIR/OneUI9Updater.apk"
chown 0:0 "$APP_DIR" "$APP_DIR/OneUI9Updater.apk"
chmod 0755 "$APP_DIR"
chmod 0644 "$APP_DIR/OneUI9Updater.apk"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$APP_DIR"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$APP_DIR/OneUI9Updater.apk"

echo "=== 2. Verify SELinux & perms ==="
ls -lZ "$APP_DIR" "$APP_DIR/OneUI9Updater.apk" || ls -la "$APP_DIR"
getfattr -n security.selinux "$APP_DIR" "$APP_DIR/OneUI9Updater.apk"

echo "=== 3. Update build.prop with One UI 9 OTA properties ==="
if [ ! -f /root/raphael-oneui9/work/b16_bak/build.prop.bak ]; then
  mkdir -p /root/raphael-oneui9/work/b16_bak
  cp -a "$BP" /root/raphael-oneui9/work/b16_bak/build.prop.bak
fi
sed -i '/^ro\.oneui9\.build\.date=/d; /^ro\.oneui9\.ota\.repo=/d' "$BP"
cat >> "$BP" <<'EOF'

# One UI 9 (raphael) GitHub OTA Updater
ro.oneui9.build.date=2026.12.27
ro.oneui9.ota.repo=LolFailKO352/oneui9-raphael
EOF
chown 0:0 "$BP"
chmod 0600 "$BP" 2>/dev/null || true
chmod --reference=/root/raphael-oneui9/work/b16_bak/build.prop.bak "$BP"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$BP"
tail -n 6 "$BP"
getfattr -n security.selinux "$BP"

echo "=== 4. Check existing FOTA/SOAgent apps (info only) ==="
ls -d "$STAGE_SYS"/priv-app/*Fota* "$STAGE_SYS"/priv-app/*SOAgent* "$STAGE_SYS"/priv-app/*Update* 2>/dev/null || echo "NONE"

echo "BAKE_UPDATER_B16=OK"
