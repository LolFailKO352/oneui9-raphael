#!/usr/bin/env bash
set -euo pipefail

SRC="/mnt/c/Users/Deeemon/raphael-oneui9/updater"
OUT_DIR="/mnt/c/Users/Deeemon/raphael-oneui9/out"
WORK="/tmp/updater_build"
SDK="/root/android-sdk"
BT="$SDK/build-tools/35.0.0"
AJAR="$SDK/platforms/android-35/android.jar"
SIGNER="/root/raphael-oneui9/bin/uber-apk-signer.jar"

rm -rf "$WORK"
mkdir -p "$WORK/gen" "$WORK/classes" "$WORK/dex" "$OUT_DIR"

echo "[1/5] aapt2 compile..."
"$BT/aapt2" compile --dir "$SRC/res" -o "$WORK/res.zip"

echo "[2/5] aapt2 link..."
"$BT/aapt2" link \
  -o "$WORK/base.apk" \
  -I "$AJAR" \
  --manifest "$SRC/AndroidManifest.xml" \
  --java "$WORK/gen" \
  --custom-package com.oneui9.raphael.updater \
  --auto-add-overlay \
  "$WORK/res.zip"

echo "[3/5] javac..."
JAVA_FILES=$(find "$SRC/src" "$WORK/gen" -name '*.java')
javac --release 11 -encoding UTF-8 -cp "$AJAR" -d "$WORK/classes" $JAVA_FILES

echo "[4/5] d8 + package..."
CLASS_FILES=$(find "$WORK/classes" -name '*.class')
"$BT/d8" --min-api 31 --lib "$AJAR" --output "$WORK/dex" $CLASS_FILES

cp "$WORK/base.apk" "$WORK/unsigned.apk"
(cd "$WORK/dex" && zip -q "$WORK/unsigned.apk" classes.dex)

"$BT/zipalign" -f -p 4 "$WORK/unsigned.apk" "$WORK/aligned.apk"

echo "[5/5] sign & verify..."
java -jar "$SIGNER" --apks "$WORK/aligned.apk" --allowResign --skipZipAlign --overwrite
"$BT/apksigner" verify --verbose "$WORK/aligned.apk"
cp -f "$WORK/aligned.apk" "$OUT_DIR/OneUI9Updater.apk"

echo "=== BUILT APK ==="
ls -lh "$OUT_DIR/OneUI9Updater.apk"
"$BT/aapt2" dump badging "$OUT_DIR/OneUI9Updater.apk" > "$WORK/badging.txt"
head -n 15 "$WORK/badging.txt"
echo "BUILD_UPDATER=OK"
