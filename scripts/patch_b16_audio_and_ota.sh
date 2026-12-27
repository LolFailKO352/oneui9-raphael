#!/usr/bin/env bash
set -euo pipefail

SYS="/root/raphael-oneui9/work/stage/system/system"
BAK="/root/raphael-oneui9/work/b16_bak"
VENDOR_APC="/mnt/c/Users/Deeemon/raphael-oneui9/out/vendor_audio_chk/audio_policy_configuration.xml"
UPDATER_APK="/mnt/c/Users/Deeemon/raphael-oneui9/out/OneUI9Updater.apk"

mkdir -p "$BAK"

echo "=== 1. Install raphael vendor audio_policy_configuration.xml as /system/etc/audio_policy_configuration_sec.xml ==="
test -f "$VENDOR_APC"
cp -f "$VENDOR_APC" "$SYS/etc/audio_policy_configuration_sec.xml"
chown 0:0 "$SYS/etc/audio_policy_configuration_sec.xml"
chmod 0644 "$SYS/etc/audio_policy_configuration_sec.xml"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$SYS/etc/audio_policy_configuration_sec.xml"
ls -la "$SYS/etc/audio_policy_configuration_sec.xml"
getfattr -n security.selinux "$SYS/etc/audio_policy_configuration_sec.xml"

echo "=== 2. Tune floating_feature.xml for raphael single mono TFA98xx speaker ==="
FF="$SYS/etc/floating_feature.xml"
if [ ! -f "$BAK/floating_feature.xml.bak" ]; then
  cp -a "$FF" "$BAK/floating_feature.xml.bak"
fi
python3 - <<'PY'
p = "/root/raphael-oneui9/work/stage/system/system/etc/floating_feature.xml"
txt = open(p, encoding="utf-8").read()
repls = [
    ("<SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DUAL_SPEAKER>TRUE</SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DUAL_SPEAKER>",
     "<SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DUAL_SPEAKER>FALSE</SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DUAL_SPEAKER>"),
    ("<SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DEFAULT_ON_DOLBY_IN_GAME>TRUE</SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DEFAULT_ON_DOLBY_IN_GAME>",
     "<SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DEFAULT_ON_DOLBY_IN_GAME>FALSE</SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DEFAULT_ON_DOLBY_IN_GAME>"),
    ("<SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DOLBY_GAME_PROFILE>TRUE</SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DOLBY_GAME_PROFILE>",
     "<SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DOLBY_GAME_PROFILE>FALSE</SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DOLBY_GAME_PROFILE>"),
    ("<SEC_FLOATING_FEATURE_AUDIO_SUPPORT_HEADTRACKING_EFFECT>TRUE</SEC_FLOATING_FEATURE_AUDIO_SUPPORT_HEADTRACKING_EFFECT>",
     "<SEC_FLOATING_FEATURE_AUDIO_SUPPORT_HEADTRACKING_EFFECT>FALSE</SEC_FLOATING_FEATURE_AUDIO_SUPPORT_HEADTRACKING_EFFECT>"),
    ("<SEC_FLOATING_FEATURE_MMFW_SUPPORT_DOLBY_AUDIO>TRUE</SEC_FLOATING_FEATURE_MMFW_SUPPORT_DOLBY_AUDIO>",
     "<SEC_FLOATING_FEATURE_MMFW_SUPPORT_DOLBY_AUDIO>FALSE</SEC_FLOATING_FEATURE_MMFW_SUPPORT_DOLBY_AUDIO>"),
    ("<SEC_FLOATING_FEATURE_MMFW_SUPPORT_MUSIC_ALBUMART_3DAUDIO>TRUE</SEC_FLOATING_FEATURE_MMFW_SUPPORT_MUSIC_ALBUMART_3DAUDIO>",
     "<SEC_FLOATING_FEATURE_MMFW_SUPPORT_MUSIC_ALBUMART_3DAUDIO>FALSE</SEC_FLOATING_FEATURE_MMFW_SUPPORT_MUSIC_ALBUMART_3DAUDIO>"),
    (",spk_stereo", ""),
    ("spk_stereo,", ""),
]
for old, new in repls:
    if old in txt:
        txt = txt.replace(old, new)
        print("PATCHED:", old[:65], "->", new[:40])
open(p, "w", encoding="utf-8").write(txt)
PY
chown 0:0 "$FF"
chmod --reference="$BAK/floating_feature.xml.bak" "$FF"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$FF"

echo "=== 3. Update build.prop (disable spatializer, keep OTA props) ==="
BP="$SYS/build.prop"
sed -i '/^ro\.audio\.spatializer_enabled=/d; /^ro\.oneui9\.build\.date=/d; /^ro\.oneui9\.ota\.repo=/d' "$BP"
cat >> "$BP" <<'EOF'
ro.audio.spatializer_enabled=false
ro.oneui9.build.date=2026.12.27
ro.oneui9.ota.repo=LolFailKO352/oneui9-raphael
EOF
chown 0:0 "$BP"
chmod --reference="$BAK/build.prop.bak" "$BP"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$BP"
tail -n 6 "$BP"

echo "=== 4. Install Settings-integrated OneUI9Updater.apk (com.wssyncmldm) ==="
test -f "$UPDATER_APK"
APP_DIR="$SYS/app/OneUI9Updater"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR"
cp -f "$UPDATER_APK" "$APP_DIR/OneUI9Updater.apk"
chown 0:0 "$APP_DIR" "$APP_DIR/OneUI9Updater.apk"
chmod 0755 "$APP_DIR"
chmod 0644 "$APP_DIR/OneUI9Updater.apk"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$APP_DIR"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$APP_DIR/OneUI9Updater.apk"
ls -lh "$APP_DIR/OneUI9Updater.apk"

echo "=== 5. Clean unused com.oneui9.raphael.updater line from allowed-system-preload-apps.xml ==="
XML="$SYS/etc/sysconfig/allowed-system-preload-apps.xml"
sed -i '/package="com\.oneui9\.raphael\.updater"/d' "$XML"
chown 0:0 "$XML"
chmod --reference="$BAK/allowed-system-preload-apps.xml.bak" "$XML"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$XML"
grep -n 'wssyncmldm' "$XML"

echo "PATCH_B16_AUDIO_AND_OTA=OK"
