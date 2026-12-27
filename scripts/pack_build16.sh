#!/usr/bin/env bash
set -euo pipefail

STAGE="/root/raphael-oneui9/work/stage"
OUT_LOCAL="/root/raphael-oneui9/out/b16"
OUT_WIN="/mnt/c/Users/Deeemon/raphael-oneui9/out/b16"

mkdir -p "$OUT_LOCAL" "$OUT_WIN"

echo "=== 1. Repack system_b16.img & product_b16.img on WSL ext4 ==="
rm -f "$OUT_LOCAL/system_b16.img" "$OUT_LOCAL/product_b16.img"

mkfs.erofs -zlz4hc,9 -E legacy-compress,noinline_data -T 1230768000 --mount-point=/ "$OUT_LOCAL/system_b16.img" "$STAGE/system"
mkfs.erofs -zlz4hc,9 -E legacy-compress,noinline_data -T 1230768000 --mount-point=/product "$OUT_LOCAL/product_b16.img" "$STAGE/product"

echo "=== 2. Verify EROFS integrity & max partition sizes ==="
SYS_SZ=$(stat -c%s "$OUT_LOCAL/system_b16.img")
PRD_SZ=$(stat -c%s "$OUT_LOCAL/product_b16.img")

echo "system_b16.img:  $SYS_SZ / 4353204224"
echo "product_b16.img: $PRD_SZ / 755945472"

test "$SYS_SZ" -le 4353204224
test "$PRD_SZ" -le 755945472

for img in system_b16.img product_b16.img; do
    echo "--- fsck.erofs $img ---"
    fsck.erofs "$OUT_LOCAL/$img"
done

echo "=== 3. Copy images to Windows output folder ==="
cp -f "$OUT_LOCAL/system_b16.img" "$OUT_WIN/"
cp -f "$OUT_LOCAL/product_b16.img" "$OUT_WIN/"
ls -lh "$OUT_WIN"
echo "=== BUILD 16 PACK COMPLETE ==="
