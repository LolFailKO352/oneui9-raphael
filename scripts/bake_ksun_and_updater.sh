#!/usr/bin/env bash
set -euo pipefail

SYS="/root/raphael-oneui9/work/stage/system/system"
BAK="/root/raphael-oneui9/work/b16_bak"
UPDATER_APK="/mnt/c/Users/Deeemon/raphael-oneui9/out/OneUI9Updater.apk"
KSUN_APK="/mnt/c/Users/Deeemon/raphael-oneui9/out/KernelSU-Next-Manager.apk"
XML="$SYS/etc/sysconfig/allowed-system-preload-apps.xml"

test -f "$UPDATER_APK"
test -f "$KSUN_APK"

echo "=== 1. Reinstall updated OneUI9Updater.apk (com.wssyncmldm) ==="
APP_DIR="$SYS/app/OneUI9Updater"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR"
cp -f "$UPDATER_APK" "$APP_DIR/OneUI9Updater.apk"
chown 0:0 "$APP_DIR" "$APP_DIR/OneUI9Updater.apk"
chmod 0755 "$APP_DIR"
chmod 0644 "$APP_DIR/OneUI9Updater.apk"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$APP_DIR" "$APP_DIR/OneUI9Updater.apk"

echo "=== 2. Preinstall KernelSU-Next Manager (kqvdie.zeykvw.hpbcyd) ==="
KSU_DIR="$SYS/app/KernelSUNextManager"
rm -rf "$KSU_DIR"
mkdir -p "$KSU_DIR"
cp -f "$KSUN_APK" "$KSU_DIR/KernelSUNextManager.apk"
chown 0:0 "$KSU_DIR" "$KSU_DIR/KernelSUNextManager.apk"
chmod 0755 "$KSU_DIR"
chmod 0644 "$KSU_DIR/KernelSUNextManager.apk"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$KSU_DIR" "$KSU_DIR/KernelSUNextManager.apk"

echo "=== 3. Allowlist KernelSU-Next Manager in allowed-system-preload-apps.xml ==="
if ! grep -q 'package="kqvdie.zeykvw.hpbcyd"' "$XML"; then
  sed -i 's|</config>|    <allowed-system-preload package="kqvdie.zeykvw.hpbcyd"/>\n</config>|' "$XML"
  echo "Allowlisted kqvdie.zeykvw.hpbcyd"
else
  echo "kqvdie.zeykvw.hpbcyd already allowlisted"
fi
chown 0:0 "$XML"
chmod --reference="$BAK/allowed-system-preload-apps.xml.bak" "$XML"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$XML"

ls -lh "$APP_DIR/OneUI9Updater.apk" "$KSU_DIR/KernelSUNextManager.apk"
tail -n 5 "$XML"
echo "BAKE_KSUN_AND_UPDATER=OK"
