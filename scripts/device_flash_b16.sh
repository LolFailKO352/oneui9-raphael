#!/sbin/sh
set -e

echo "=== 1. Unmount logical partitions if mounted ==="
for m in /system_root /system /system_ext /product; do
  umount "$m" 2>/dev/null || true
done

echo "=== 2. Verify mapper sizes ==="
SYS_MAX=$(blockdev --getsize64 /dev/block/mapper/system)
PRD_MAX=$(blockdev --getsize64 /dev/block/mapper/product)
echo "mapper system=$SYS_MAX product=$PRD_MAX"

echo "=== 3. Write Build 16 system & product images ==="
dd if=/data/oneui9_b16/system_b16.img of=/dev/block/mapper/system bs=4M
dd if=/data/oneui9_b16/product_b16.img of=/dev/block/mapper/product bs=4M
sync

echo "=== 4. Verify EROFS mounts & Build 16 patches ==="
mkdir -p /tmp/mnt_sys /tmp/mnt_prod
mount -t erofs -o ro /dev/block/mapper/system /tmp/mnt_sys
mount -t erofs -o ro /dev/block/mapper/product /tmp/mnt_prod

ls -lh /tmp/mnt_sys/system/framework/telephony-common.jar \
       /tmp/mnt_sys/system/apex/com.android.bt.apex \
       /tmp/mnt_sys/system/lib64/libsec_wvkprov_serverHal.so \
       /tmp/mnt_sys/system/priv-app/MiuiCamera/MiuiCamera.apk \
       /tmp/mnt_sys/system/priv-app/MiuiCamera/lib/arm64/libcamera_algoup_jni.xiaomi.so \
       /tmp/mnt_sys/system/etc/permissions/privapp-permissions-miuicamera.xml \
       /tmp/mnt_sys/system/etc/audio_policy_configuration_sec.xml \
       /tmp/mnt_sys/system/app/OneUI9Updater/OneUI9Updater.apk \
       /tmp/mnt_sys/system/app/KernelSUNextManager/KernelSUNextManager.apk \
       /tmp/mnt_sys/system/app/KernelSUNextManager/lib/arm64/libkernelsu.so \
       /tmp/mnt_sys/system/priv-app/DressRoom/DressRoom.apk
test ! -d /tmp/mnt_prod/priv-app/MiuiCamera && echo "PROD_CAM_MOVED=OK"
test ! -d /tmp/mnt_sys/system/priv-app/NetworkDiagnostic && echo "NETDIAG_REMOVED=OK"
test ! -d /tmp/mnt_sys/system/priv-app/BeaconManager && echo "BEACON_REMOVED=OK"
test ! -d /tmp/mnt_sys/system/app/BluetoothAgent && echo "BTAGENT_REMOVED=OK"
grep -E '^ro\.oneui9\.(build\.date|ota\.repo)=' /tmp/mnt_sys/system/build.prop && echo "OTA_PROPS=OK"

umount /tmp/mnt_sys /tmp/mnt_prod
rmdir /tmp/mnt_sys /tmp/mnt_prod

echo "=== 5. Wipe temp staging, dalvik/ART caches, package_cache, tombstones, anr ==="
rm -rf /data/oneui9_b16
rm -f /data/system/package-watchdog.xml /data/log/rescueparty_log
rm -rf /data/log/dumpstate* /data/system/shutdown-checkpoints/*
rm -rf /data/tombstones/* /data/anr/* /data/dalvik-cache/* /data/system/package_cache/*
rm -rf /data/misc/apexdata/com.android.art/dalvik-cache/* /data/misc/odrefresh/*
sync
echo "=== FLASH B16 OK ==="
