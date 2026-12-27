#!/usr/bin/env bash
set -euo pipefail

STAGE="/root/raphael-oneui9/work/stage/system/system"
BAK="/root/raphael-oneui9/work/b16_bak"
VK="$STAGE/lib64/libvkmanager.so"

mkdir -p "$BAK"
[ -f "$BAK/libvkmanager.so" ] || cp -a "$VK" "$BAK/libvkmanager.so"

echo "=== 1. Patch libvkmanager.so AServiceManager_getService@plt (0x6d40) -> return NULL immediately ==="
cp -f "$BAK/libvkmanager.so" "$VK"
python3 - <<'PY'
p = "/root/raphael-oneui9/work/stage/system/system/lib64/libvkmanager.so"
b = bytearray(open(p, "rb").read())
old = bytes.fromhex("100000d011a241f910020d9120021fd6")  # adrp/ldr/add/br @ 0x6d40
new = bytes.fromhex("e0031faac0035fd61f2003d51f2003d5")  # mov x0, xzr; ret; nop; nop
cur = bytes(b[0x6d40:0x6d50])
assert cur == old, f"Unexpected bytes at 0x6d40: {cur.hex()} (expected {old.hex()})"
b[0x6d40:0x6d50] = new
open(p, "wb").write(b)
print("Patched libvkmanager.so @ 0x6d40 successfully")
PY

chmod 0644 "$VK"
chown 0:0 "$VK"
setfattr -n security.selinux -v "u:object_r:system_lib_file:s0" "$VK"
rm -f "$VK.fsv_meta"

echo "=== Verify patched PLT disassembly ==="
llvm-objdump -d --start-address=0x6d40 --stop-address=0x6d58 "$VK"

echo "=== 2. Add init.raphael_color.rc to reset stale persist.sys.sf color props on boot ==="
RC="$STAGE/etc/init/init.raphael_color.rc"
cat > "$RC" <<'EOF'
# Enforce vivid OLED color calibration for raphael EA8076 panel
on post-fs-data
    setprop persist.sys.sf.color_mode 0
    setprop persist.sys.sf.native_mode 2
    setprop persist.sys.sf.color_saturation 1.18
EOF
chmod 0644 "$RC"
chown 0:0 "$RC"
chcon --reference="$STAGE/etc/init/init.sysfw.rc" "$RC" 2>/dev/null || setfattr -n security.selinux -v "u:object_r:system_file:s0" "$RC"
ls -laZ "$RC" 2>/dev/null || ls -la "$RC"
getfattr -d -m - "$RC" || true
echo "=== DONE patch_vk_bt_and_color.sh ==="
