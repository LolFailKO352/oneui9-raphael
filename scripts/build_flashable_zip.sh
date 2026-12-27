#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-2026.12.27}"
SYS_IMG="/root/raphael-oneui9/out/b16/system_b16.img"
EXT_IMG="/mnt/c/Users/Deeemon/raphael-oneui9/out/b14/system_ext_b14.img"
PRD_IMG="/root/raphael-oneui9/out/b16/product_b16.img"
AK3_ZIP="/mnt/c/Users/Deeemon/raphael-oneui9/out/Raphael-4.14.357-KSUN-SuSFS-UVC-NFLOG-AnyKernel3.zip"
WORK="/root/raphael-oneui9/work/zip_build"
OUT_WIN="/mnt/c/Users/Deeemon/raphael-oneui9/out/release_${VERSION}"
ZIP_NAME="OneUI9-S948B-raphael-${VERSION}.zip"
SPLIT_LIMIT="1900M"

for f in "$SYS_IMG" "$EXT_IMG" "$PRD_IMG" "$AK3_ZIP"; do
  test -f "$f" || { echo "MISSING: $f"; exit 1; }
done

SYS_SZ=$(stat -c%s "$SYS_IMG")
EXT_SZ=$(stat -c%s "$EXT_IMG")
PRD_SZ=$(stat -c%s "$PRD_IMG")

echo "=== 1. Prepare staging dir ==="
rm -rf "$WORK" "$OUT_WIN"
mkdir -p "$WORK/pkg/META-INF/com/google/android" "$OUT_WIN"

echo "=== 2. Copy AnyKernel3 zip & extract update-binary ==="
cp -f "$AK3_ZIP" "$WORK/pkg/kernel-ak3.zip"
unzip -p "$AK3_ZIP" META-INF/com/google/android/update-binary > "$WORK/pkg/META-INF/com/google/android/ak3-update-binary"
chmod 0755 "$WORK/pkg/META-INF/com/google/android/ak3-update-binary"

echo "=== 3. Compress images with zstd -T0 -6 ==="
zstd -T0 -6 -q -c "$SYS_IMG" > "$WORK/system.img.zst"
echo "system.img.zst size: $(stat -c%s "$WORK/system.img.zst") bytes"
split -b 900M -d -a 2 "$WORK/system.img.zst" "$WORK/pkg/system.img.zst."
rm -f "$WORK/system.img.zst"
SYS_PARTS=$(cd "$WORK/pkg" && ls system.img.zst.[0-9][0-9] | sort | tr '\n' ' ')
echo "system.img.zst chunks: $SYS_PARTS"

zstd -T0 -6 -q -c "$EXT_IMG" > "$WORK/pkg/system_ext.img.zst"
echo "system_ext.img.zst size: $(stat -c%s "$WORK/pkg/system_ext.img.zst") bytes"

zstd -T0 -6 -q -c "$PRD_IMG" > "$WORK/pkg/product.img.zst"
echo "product.img.zst size: $(stat -c%s "$WORK/pkg/product.img.zst") bytes"

echo "=== 4. Add sample oneui9_options.conf ==="
cat > "$WORK/pkg/oneui9_options.conf.example" <<'EOF'
# Optional unattended configuration for One UI 9.0 (raphael) ZIP installer.
# Copy to /sdcard/oneui9_options.conf (/data/media/0/oneui9_options.conf)
# to skip Volume-Key prompts during both manual flashes and OTA updates.
FLASH_ROM=1
FLASH_KERNEL=1
WIPE_CACHE=1
EOF

echo "=== 5. Write META-INF update-binary (Volume-Key + config + unattended OTA) ==="
cat > "$WORK/pkg/META-INF/com/google/android/updater-script" <<'EOF'
#MAGISK
EOF

cat > "$WORK/pkg/META-INF/com/google/android/update-binary" <<EOF
#!/sbin/sh
OUTFD=\$2
ZIPFILE=\$3

ui_print() {
  if [ -n "\$OUTFD" ] && [ -e "/proc/self/fd/\$OUTFD" ]; then
    echo "ui_print \$1" >&\$OUTFD
    echo "ui_print" >&\$OUTFD
  else
    echo "\$1"
  fi
}

abort() {
  ui_print "ERROR: \$1"
  umount /tmp/oneui9_chk 2>/dev/null || true
  rm -rf /tmp/oneui9_ak3 /tmp/oneui9_chk /tmp/oneui9_u_err /tmp/oneui9_key
  exit 1
}

# Defaults (recommended)
FLASH_ROM=1
FLASH_KERNEL=1
WIPE_CACHE=1

ui_print "========================================"
ui_print " One UI 9.0 (SM-S948B / Android 17)"
ui_print " Xiaomi Redmi K20 Pro / Mi 9T Pro"
ui_print " Build: ${VERSION}"
ui_print "========================================"

DEV="\$(getprop ro.product.device)"
[ -z "\$DEV" ] && DEV="\$(getprop ro.build.product)"
case "\$DEV" in
  *raphael*|"" )
    ui_print "Device check: \${DEV:-unknown} (OK)"
    ;;
  * )
    abort "Unsupported device '\$DEV' (expected raphael)"
    ;;
esac

# Load saved options if present
OPT_FILE=""
for f in /data/media/0/oneui9_options.conf /sdcard/oneui9_options.conf; do
  if [ -f "\$f" ]; then
    OPT_FILE="\$f"
    break
  fi
done

if [ -n "\$OPT_FILE" ]; then
  ui_print "Loaded config: \$OPT_FILE"
  while IFS='=' read -r k v; do
    v=\$(echo "\$v" | tr -d ' \r\t')
    case "\$k" in
      FLASH_ROM)    [ "\$v" = "0" -o "\$v" = "1" ] && FLASH_ROM="\$v" ;;
      FLASH_KERNEL) [ "\$v" = "0" -o "\$v" = "1" ] && FLASH_KERNEL="\$v" ;;
      WIPE_CACHE)   [ "\$v" = "0" -o "\$v" = "1" ] && WIPE_CACHE="\$v" ;;
    esac
  done < "\$OPT_FILE"
fi

# Detect unattended OTA mode (OpenRecoveryScript) or saved config
INTERACTIVE=1
if [ -f /cache/recovery/openrecoveryscript ] || [ -n "\$OPT_FILE" ] || [ "\$ONEUI9_AUTO" = "1" ]; then
  INTERACTIVE=0
  ui_print "Mode: Unattended OTA / config"
fi

# Check Volume-Key helper availability (getevent)
if [ "\$INTERACTIVE" = "1" ] && ! command -v getevent >/dev/null 2>&1; then
  INTERACTIVE=0
  ui_print "getevent unavailable -> using recommended defaults"
fi

# Read single Volume Up (1) or Volume Down (0) press with timeout -> default
read_vol_key() {
  LABEL="\$1"
  DEFAULT="\$2"
  DEF_TXT="YES"
  [ "\$DEFAULT" = "0" ] && DEF_TXT="NO"
  ui_print " "
  ui_print "\$LABEL"
  ui_print "  [Vol+ = YES]   [Vol- = NO]   (default \$DEF_TXT in 8s)"
  rm -f /tmp/oneui9_key
  (
    getevent -lq 2>/dev/null | while read -r line; do
      case "\$line" in
        *KEY_VOLUMEUP*DOWN*)   echo "1" > /tmp/oneui9_key; break ;;
        *KEY_VOLUMEDOWN*DOWN*) echo "0" > /tmp/oneui9_key; break ;;
      esac
    done
  ) &
  GE_PID=\$!
  t=0
  while [ "\$t" -lt 8 ]; do
    if [ -s /tmp/oneui9_key ]; then
      break
    fi
    sleep 1
    t=\$((t + 1))
  done
  kill "\$GE_PID" 2>/dev/null || true
  killall getevent 2>/dev/null || true
  if [ -s /tmp/oneui9_key ]; then
    RES=\$(cat /tmp/oneui9_key)
    rm -f /tmp/oneui9_key
    [ "\$RES" = "1" ] && ui_print "  -> Selected: YES" || ui_print "  -> Selected: NO"
    return "\$RES"
  fi
  ui_print "  -> Timeout: \$DEF_TXT"
  return "\$DEFAULT"
}

if [ "\$INTERACTIVE" = "1" ]; then
  ui_print "Mode: Interactive (Volume Keys)"
  read_vol_key "1/3 Flash One UI 9.0 ROM (system + system_ext + product)?" 1
  FLASH_ROM=\$?
  read_vol_key "2/3 Flash Kernel 4.14.357 (KSU-Next v3.2.0 + SuSFS + UVC)?" 1
  FLASH_KERNEL=\$?
  read_vol_key "3/3 Wipe ART/Dalvik cache, package_cache, tombstones & ANR?" 1
  WIPE_CACHE=\$?
fi

ui_print "----------------------------------------"
ui_print "Plan: ROM=\$FLASH_ROM  KERNEL=\$FLASH_KERNEL  WIPE_CACHE=\$WIPE_CACHE"
ui_print "----------------------------------------"

if [ "\$FLASH_ROM" = "1" ]; then
  ZSTD=""
  if [ -x /sbin/zstd ]; then
    ZSTD="/sbin/zstd"
  elif command -v zstd >/dev/null 2>&1; then
    ZSTD="\$(command -v zstd)"
  else
    abort "zstd binary not found in recovery (use OrangeFox)"
  fi

  ui_print "Unmounting logical partitions..."
  for m in /system_root /system /system_ext /product; do
    umount "\$m" 2>/dev/null || true
  done

  for p in system system_ext product; do
    [ -b "/dev/block/mapper/\$p" ] || abort "Missing /dev/block/mapper/\$p"
  done

  SYS_MAX=\$(blockdev --getsize64 /dev/block/mapper/system)
  EXT_MAX=\$(blockdev --getsize64 /dev/block/mapper/system_ext)
  PRD_MAX=\$(blockdev --getsize64 /dev/block/mapper/product)
  ui_print "Mapper sizes: sys=\$SYS_MAX ext=\$EXT_MAX prd=\$PRD_MAX"

  [ "\$SYS_MAX" -ge ${SYS_SZ} ] || abort "mapper/system (\$SYS_MAX) < ${SYS_SZ}"
  [ "\$EXT_MAX" -ge ${EXT_SZ} ] || abort "mapper/system_ext (\$EXT_MAX) < ${EXT_SZ}"
  [ "\$PRD_MAX" -ge ${PRD_SZ} ] || abort "mapper/product (\$PRD_MAX) < ${PRD_SZ}"

  PARTS="${SYS_PARTS}"
  [ -n "\$PARTS" ] || abort "No system.img.zst chunks found"
  ui_print "Flashing system (EROFS)..."
  rm -f /tmp/oneui9_u_err
  (
    for part in \$PARTS; do
      ui_print "  -> \$part"
      unzip -p "\$ZIPFILE" "\$part" || { touch /tmp/oneui9_u_err; exit 1; }
    done
  ) | "\$ZSTD" -d -c | dd of=/dev/block/mapper/system bs=4M || abort "Failed writing system"
  [ ! -f /tmp/oneui9_u_err ] || abort "Failed extracting system chunks"

  for item in "system_ext.img.zst:/dev/block/mapper/system_ext:system_ext" "product.img.zst:/dev/block/mapper/product:product"; do
    ENTRY=\$(echo "\$item" | cut -d: -f1)
    DEST=\$(echo "\$item" | cut -d: -f2)
    LABEL=\$(echo "\$item" | cut -d: -f3)
    ui_print "Flashing \$LABEL (EROFS)..."
    rm -f /tmp/oneui9_u_err
    (unzip -p "\$ZIPFILE" "\$ENTRY" || { touch /tmp/oneui9_u_err; exit 1; }) | "\$ZSTD" -d -c | dd of="\$DEST" bs=4M || abort "Failed writing \$LABEL"
    [ ! -f /tmp/oneui9_u_err ] || abort "Failed extracting \$LABEL"
  done
  sync

  ui_print "Verifying EROFS partitions..."
  mkdir -p /tmp/oneui9_chk
  mount -t erofs -o ro /dev/block/mapper/system /tmp/oneui9_chk || abort "system EROFS mount failed"
  [ -f /tmp/oneui9_chk/system/build.prop ] || abort "system/build.prop missing"
  umount /tmp/oneui9_chk
  mount -t erofs -o ro /dev/block/mapper/product /tmp/oneui9_chk || abort "product EROFS mount failed"
  umount /tmp/oneui9_chk
  mount -t erofs -o ro /dev/block/mapper/system_ext /tmp/oneui9_chk || abort "system_ext EROFS mount failed"
  umount /tmp/oneui9_chk
  rmdir /tmp/oneui9_chk
else
  ui_print "Skipping ROM partitions (FLASH_ROM=0)."
fi

if [ "\$FLASH_KERNEL" = "1" ]; then
  ui_print "Flashing kernel (4.14.357 KSUN-SuSFS-UVC-NFLOG) + dtbo..."
  rm -rf /tmp/oneui9_ak3
  mkdir -p /tmp/oneui9_ak3
  unzip -p "\$ZIPFILE" kernel-ak3.zip > /tmp/oneui9_ak3/kernel-ak3.zip || abort "Failed extracting kernel-ak3.zip"
  unzip -p "\$ZIPFILE" META-INF/com/google/android/ak3-update-binary > /tmp/oneui9_ak3/ak3-update-binary || abort "Failed extracting ak3-update-binary"
  chmod 0755 /tmp/oneui9_ak3/ak3-update-binary
  sh /tmp/oneui9_ak3/ak3-update-binary 3 "\$OUTFD" /tmp/oneui9_ak3/kernel-ak3.zip || abort "AnyKernel3 failed"
  rm -rf /tmp/oneui9_ak3
else
  ui_print "Skipping kernel flash (FLASH_KERNEL=0)."
fi

if [ "\$WIPE_CACHE" = "1" ]; then
  ui_print "Cleaning caches, tombstones & ANRs..."
  rm -f /data/system/package-watchdog.xml /data/log/rescueparty_log
  rm -rf /data/log/dumpstate* /data/system/shutdown-checkpoints/*
  rm -rf /data/tombstones/* /data/anr/* /data/dalvik-cache/* /data/system/package_cache/*
  rm -rf /data/misc/apexdata/com.android.art/dalvik-cache/* /data/misc/odrefresh/*
fi

# Persist chosen options for future OTA updates if interactive
if [ -d /data/media/0 ] && [ -z "\$OPT_FILE" ] && [ "\$INTERACTIVE" = "1" ]; then
  printf 'FLASH_ROM=%s\nFLASH_KERNEL=%s\nWIPE_CACHE=%s\n' "\$FLASH_ROM" "\$FLASH_KERNEL" "\$WIPE_CACHE" > /data/media/0/oneui9_options.conf 2>/dev/null || true
fi

sync
ui_print "========================================"
ui_print " One UI 9.0 (${VERSION}) done!"
ui_print " Clean install? Format Data -> yes"
ui_print " Panel note: EA8076 hardware max 60 Hz"
ui_print "========================================"
exit 0
EOF
chmod 0755 "$WORK/pkg/META-INF/com/google/android/update-binary"

echo "=== 6. Validate update-binary POSIX syntax ==="
sh -n "$WORK/pkg/META-INF/com/google/android/update-binary" && echo "SYNTAX_OK"

echo "=== 7. Package ZIP (store-only -0 for .zst/.zip assets) ==="
(cd "$WORK/pkg" && zip -0 -r "$WORK/$ZIP_NAME" .)

ZIP_BYTES=$(stat -c%s "$WORK/$ZIP_NAME")
echo "Final ZIP: $ZIP_NAME ($ZIP_BYTES bytes)"

echo "=== 8. Test ZIP integrity ==="
unzip -t "$WORK/$ZIP_NAME" | tail -n 10

echo "=== 9. Compute SHA-256 & prepare GitHub release assets ==="
FULL_SHA=$(sha256sum "$WORK/$ZIP_NAME" | awk '{print $1}')
echo "$FULL_SHA  $ZIP_NAME" > "$OUT_WIN/SHA256SUMS.txt"

LIMIT_BYTES=$((1900 * 1024 * 1024))
if [ "$ZIP_BYTES" -gt "$LIMIT_BYTES" ]; then
  echo "Splitting ZIP at $SPLIT_LIMIT for GitHub Releases 2 GiB asset limit..."
  split -b "$SPLIT_LIMIT" -d -a 3 "$WORK/$ZIP_NAME" "$OUT_WIN/${ZIP_NAME}."
  IDX=1
  TMP_PARTS=()
  for f in $(ls "$OUT_WIN/${ZIP_NAME}."[0-9][0-9][0-9] | sort); do
    printf -v NEWF "%s/%s.%03d" "$OUT_WIN" "$ZIP_NAME" "$IDX"
    mv "$f" "$NEWF.tmp"
    TMP_PARTS+=("$NEWF")
    IDX=$((IDX + 1))
  done
  for NEWF in "${TMP_PARTS[@]}"; do
    mv "$NEWF.tmp" "$NEWF"
  done
  (cd "$OUT_WIN" && sha256sum "${ZIP_NAME}."[0-9][0-9][0-9] >> SHA256SUMS.txt)
  PARTS_JSON=$(cd "$OUT_WIN" && python3 -c 'import glob,json; print(json.dumps(sorted(glob.glob("*.zip.[0-9][0-9][0-9]"))))')
else
  cp -f "$WORK/$ZIP_NAME" "$OUT_WIN/$ZIP_NAME"
  PARTS_JSON="[\"$ZIP_NAME\"]"
fi

python3 - "$OUT_WIN/update.json" "$VERSION" "$ZIP_NAME" "$FULL_SHA" "$ZIP_BYTES" "$PARTS_JSON" <<'PY'
import json, sys
out, ver, zname, sha, size, parts_json = sys.argv[1:]
data = {
    "version": ver,
    "zipName": zname,
    "sha256": sha,
    "totalBytes": int(size),
    "parts": json.loads(parts_json),
    "notes": f"One UI 9.0 (SM-S948B / Android 17) port for Xiaomi Redmi K20 Pro / Mi 9T Pro (raphael), build {ver}."
}
with open(out, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
PY

echo "=== RELEASE ASSETS ==="
ls -lh "$OUT_WIN"
cat "$OUT_WIN/update.json"
cat "$OUT_WIN/SHA256SUMS.txt"
echo "BUILD_FLASHABLE_ZIP=OK"
