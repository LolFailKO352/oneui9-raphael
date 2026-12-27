#!/usr/bin/env bash
set -euo pipefail

APK_IN="/tmp/inf_wp/s8port/build/infinity-wallpaper.apk"
WORK="/tmp/s8_clean_work"
APKTOOL="/root/raphael-oneui9/bin/apktool.jar"
SIGNER="/root/raphael-oneui9/bin/uber-apk-signer.jar"
BT="/root/android-sdk/build-tools/35.0.0"
STAGE_SYS="/root/raphael-oneui9/work/stage/system/system"
STAGE_PRD="/root/raphael-oneui9/work/stage/product"

echo "=== 1. Strip CalibrationWallpaper ('Infinity panel test chart') from S8InfinityWallpaper.apk ==="
rm -rf "$WORK"
mkdir -p "$WORK"
java -Xmx2g -jar "$APKTOOL" d -f "$APK_IN" -o "$WORK/dec" >/dev/null

python3 - <<'PY'
import re
p = "/tmp/s8_clean_work/dec/AndroidManifest.xml"
s = open(p, encoding="utf-8").read()
pat = re.compile(r'\s*<service[^>]*android:name="com\.infinity\.wallpaper\.CalibrationWallpaper"[^>]*>.*?</service>', re.S)
new_s, n = pat.subn("", s)
assert n == 1, f"Expected 1 CalibrationWallpaper service, removed {n}"
open(p, "w", encoding="utf-8").write(new_s)
print("Removed CalibrationWallpaper cleanly from AndroidManifest.xml")
PY

java -Xmx2g -jar "$APKTOOL" b -f "$WORK/dec" -o "$WORK/unsigned.apk" >/dev/null
"$BT/zipalign" -f -p 4 "$WORK/unsigned.apk" "$WORK/aligned.apk"
java -jar "$SIGNER" --apks "$WORK/aligned.apk" --allowResign --skipZipAlign --overwrite
"$BT/apksigner" verify --verbose "$WORK/aligned.apk" | head -n 8
cp -f "$WORK/aligned.apk" /mnt/c/Users/Deeemon/raphael-oneui9/out/S8InfinityWallpaper.apk

echo "=== 2. Remove static InfinityWallpapers & install spotless S8InfinityWallpaper into /product/app ==="
rm -rf "$STAGE_PRD/app/InfinityWallpapers" "$STAGE_PRD/app/S8InfinityWallpaper"
mkdir -p "$STAGE_PRD/app/S8InfinityWallpaper"
cp -f "$WORK/aligned.apk" "$STAGE_PRD/app/S8InfinityWallpaper/S8InfinityWallpaper.apk"
chown -R 0:0 "$STAGE_PRD/app/S8InfinityWallpaper"
chmod 0755 "$STAGE_PRD/app/S8InfinityWallpaper"
chmod 0644 "$STAGE_PRD/app/S8InfinityWallpaper/S8InfinityWallpaper.apk"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$STAGE_PRD/app/S8InfinityWallpaper"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$STAGE_PRD/app/S8InfinityWallpaper/S8InfinityWallpaper.apk"

echo "=== 3. Update allowed-system-preload-apps.xml (keep com.infinity.wallpaper, drop com.oneui9.raphael.wallpapers) ==="
python3 - <<'PY'
p = "/root/raphael-oneui9/work/stage/system/system/etc/sysconfig/allowed-system-preload-apps.xml"
lines = open(p, encoding="utf-8").read().splitlines(True)
out = [ln for ln in lines if "com.oneui9.raphael.wallpapers" not in ln]
txt = "".join(out)
if "com.infinity.wallpaper" not in txt:
    txt = txt.replace("</config>", '    <allowed-system-preload package="com.infinity.wallpaper"/>\n</config>', 1)
open(p, "w", encoding="utf-8").write(txt)
PY
tail -n 6 "$STAGE_SYS/etc/sysconfig/allowed-system-preload-apps.xml"

echo "=== 4. Repack system_b16.img & product_b16.img ==="
bash /mnt/c/Users/Deeemon/raphael-oneui9/scripts/pack_build16.sh

echo "=== 5. Build hybrid flashable ZIP & split assets for GitHub Release 2026.12.27 ==="
bash /mnt/c/Users/Deeemon/raphael-oneui9/scripts/build_flashable_zip.sh 2026.12.27
echo "=== ALL_FINAL_BUILD_OK ==="
