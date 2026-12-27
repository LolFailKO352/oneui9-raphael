#!/usr/bin/env bash
set -euo pipefail

KDIR="/root/raphael-oneui9/kernel/kernel_xiaomi_raphael"
OUT="/root/raphael-oneui9/kernel/out"
CLANG="/root/raphael-oneui9/kernel/clang/bin"
AK3="/root/raphael-oneui9/kernel/AnyKernel3"
DIST="/mnt/c/Users/Deeemon/raphael-oneui9/out"

export PATH="$CLANG:$PATH"
export ARCH=arm64
export SUBARCH=arm64

cd "$KDIR"

# Patch security/selinux/selinuxfs.c so user-build init cannot force enforcing=1 during bring-up!
python3 - <<'PY'
p = "security/selinux/selinuxfs.c"
s = open(p).read()
if "RAPHAEL_FORCE_PERMISSIVE" not in s:
    # Find sel_write_enforce and force new_value = 0
    idx = s.find("static ssize_t sel_write_enforce")
    assert idx != -1, "sel_write_enforce not found"
    target = "new_value = !!new_value;"
    tidx = s.find(target, idx)
    assert tidx != -1, "target check not found in sel_write_enforce"
    s = s[:tidx] + "new_value = 0; /* RAPHAEL_FORCE_PERMISSIVE */" + s[tidx + len(target):]
    open(p, "w").write(s)
    print("Patched sel_write_enforce -> always permissive for One UI 9 bring-up!")
else:
    print("Already patched!")
PY

make -j"$(nproc)" O="$OUT" \
  ARCH=arm64 \
  CC=clang \
  LLVM=1 \
  LLVM_IAS=1 \
  CROSS_COMPILE=aarch64-linux-gnu- \
  CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  KCFLAGS="-Wno-vla-extension -Wno-error=vla-extension -Wno-error=unterminated-string-initialization -Wno-error=default-const-init-var-unsafe -Wno-error=default-const-init-field-unsafe -Wno-error=enum-conversion" \
  Image.gz-dtb dtbo.img

# Clean AnyKernel3 zip (only ONE write_boot!)
rm -rf /tmp/ak3_build
cp -a "$AK3" /tmp/ak3_build
rm -rf /tmp/ak3_build/.git /tmp/ak3_build/README.md
cp "$OUT/arch/arm64/boot/Image.gz-dtb" /tmp/ak3_build/
cp "$OUT/arch/arm64/boot/dtbo.img" /tmp/ak3_build/

cat <<'EOF' > /tmp/ak3_build/anykernel.sh
### AnyKernel3 Ramdisk Mod Script
properties() { '
kernel.string=Raphael 4.14.357 OneUI9 Kernel (KSU-Next + SuSFS + EROFS + UVC + Permissive)
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=raphael
device.name2=raphaelin
device.name3=Redmi K20 Pro
device.name4=Mi 9T Pro
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; }

boot_attributes() {
set_perm_recursive 0 0 755 644 $RAMDISK/*;
set_perm_recursive 0 0 750 750 $RAMDISK/init* $RAMDISK/sbin;
}

BLOCK=/dev/block/bootdevice/by-name/boot;
IS_SLOT_DEVICE=0;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

. tools/ak3-core.sh;

dump_boot;
patch_cmdline "androidboot.selinux" "androidboot.selinux=permissive";
write_boot;
EOF

cd /tmp/ak3_build
rm -f "$DIST/Raphael-4.14.357-KSUN-SuSFS-UVC-AnyKernel3.zip"
zip -r9 "$DIST/Raphael-4.14.357-KSUN-SuSFS-UVC-AnyKernel3.zip" ./*
ls -lh "$DIST/Raphael-4.14.357-KSUN-SuSFS-UVC-AnyKernel3.zip"
