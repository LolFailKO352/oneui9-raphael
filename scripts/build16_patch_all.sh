#!/usr/bin/env bash
set -euo pipefail

STAGE="/root/raphael-oneui9/work/stage"
SYS="$STAGE/system/system"
PROD="$STAGE/product"
TEL_OUT="/tmp/tel_dec"
APKTOOL="/root/raphael-oneui9/bin/apktool.jar"

echo "=== 1. Patch telephony-common smali (GsmCdmaPhone + PhoneSwitcherForMultiSim) ==="
python3 - <<'PY'
# 1a. GsmCdmaPhone.isUiccApplicationsEnabled(): default null -> true (for IRadio@1.4)
gsm_p = "/tmp/tel_dec/smali/com/android/internal/telephony/GsmCdmaPhone.smali"
gsm = open(gsm_p, encoding="utf-8").read()
t_uicc = """.method public blacklist isUiccApplicationsEnabled()Z
    .locals 0

    .line 6064
    iget-object p0, p0, Lcom/android/internal/telephony/GsmCdmaPhone;->mUiccApplicationsEnabled:Ljava/lang/Boolean;

    if-nez p0, :cond_0

    const/4 p0, 0x0

    return p0"""
r_uicc = """.method public blacklist isUiccApplicationsEnabled()Z
    .locals 0

    .line 6064
    iget-object p0, p0, Lcom/android/internal/telephony/GsmCdmaPhone;->mUiccApplicationsEnabled:Ljava/lang/Boolean;

    if-nez p0, :cond_0

    const/4 p0, 0x1

    return p0"""
if r_uicc not in gsm:
    assert gsm.count(t_uicc) == 1, f"Expected count=1 for GsmCdmaPhone.isUiccApplicationsEnabled, got {gsm.count(t_uicc)}"
    gsm = gsm.replace(t_uicc, r_uicc, 1)
    open(gsm_p, "w", encoding="utf-8").write(gsm)
    print("Patched GsmCdmaPhone.isUiccApplicationsEnabled -> true when null")
else:
    print("GsmCdmaPhone.isUiccApplicationsEnabled already patched")

# 1b. PhoneSwitcherForMultiSim.handleRilCommands(): use mCi.setDataAllowed instead of dead mSemCi.secSetDataAllowed
ps_p = "/tmp/tel_dec/smali/com/android/internal/telephony/data/PhoneSwitcherForMultiSim.smali"
ps = open(ps_p, encoding="utf-8").read()

t_ps1 = """    iget-object v0, v0, Lcom/android/internal/telephony/SemPhoneInternal;->mSemCi:Lcom/android/internal/telephony/SemCommandsInterface;

    invoke-virtual {p0, p2}, Lcom/android/internal/telephony/data/PhoneSwitcher;->isPhoneActive(I)Z

    move-result p2

    iget p0, p0, Lcom/android/internal/telephony/data/PhoneSwitcher;->mPreferredDataPhoneId:I

    invoke-interface {v0, p2, p1, p0}, Lcom/android/internal/telephony/SemCommandsInterface;->secSetDataAllowed(ZLandroid/os/Message;I)V"""

r_ps1 = """    iget-object v0, v0, Lcom/android/internal/telephony/Phone;->mCi:Lcom/android/internal/telephony/CommandsInterface;

    invoke-virtual {p0, p2}, Lcom/android/internal/telephony/data/PhoneSwitcher;->isPhoneActive(I)Z

    move-result p2

    invoke-interface {v0, p2, p1}, Lcom/android/internal/telephony/CommandsInterface;->setDataAllowed(ZLandroid/os/Message;)V"""

t_ps2 = """    iget-object v0, v0, Lcom/android/internal/telephony/SemPhoneInternal;->mSemCi:Lcom/android/internal/telephony/SemCommandsInterface;

    if-nez v2, :cond_6

    .line 316
    invoke-virtual {p0, p2}, Lcom/android/internal/telephony/data/PhoneSwitcher;->isPhoneActive(I)Z

    move-result p2

    iget p0, p0, Lcom/android/internal/telephony/data/PhoneSwitcher;->mPreferredDataPhoneId:I

    invoke-interface {v0, p2, p1, p0}, Lcom/android/internal/telephony/SemCommandsInterface;->secSetDataAllowed(ZLandroid/os/Message;I)V

    return-void

    .line 318
    :cond_6
    invoke-virtual {p0, p2}, Lcom/android/internal/telephony/data/PhoneSwitcher;->isPhoneActive(I)Z

    move-result p0

    invoke-interface {v0, p0, p1, v1}, Lcom/android/internal/telephony/SemCommandsInterface;->secSetDataAllowed(ZLandroid/os/Message;I)V"""

r_ps2 = """    iget-object v0, v0, Lcom/android/internal/telephony/Phone;->mCi:Lcom/android/internal/telephony/CommandsInterface;

    invoke-virtual {p0, p2}, Lcom/android/internal/telephony/data/PhoneSwitcher;->isPhoneActive(I)Z

    move-result p0

    invoke-interface {v0, p0, p1}, Lcom/android/internal/telephony/CommandsInterface;->setDataAllowed(ZLandroid/os/Message;)V

    return-void"""

if r_ps1 not in ps:
    assert ps.count(t_ps1) == 1, f"Expected count=1 for PhoneSwitcher t_ps1, got {ps.count(t_ps1)}"
    ps = ps.replace(t_ps1, r_ps1, 1)
    print("Patched PhoneSwitcherForMultiSim site 1 -> mCi.setDataAllowed")
else:
    print("PhoneSwitcherForMultiSim site 1 already patched")

if r_ps2 not in ps:
    assert ps.count(t_ps2) == 1, f"Expected count=1 for PhoneSwitcher t_ps2, got {ps.count(t_ps2)}"
    ps = ps.replace(t_ps2, r_ps2, 1)
    print("Patched PhoneSwitcherForMultiSim site 2 -> mCi.setDataAllowed")
else:
    print("PhoneSwitcherForMultiSim site 2 already patched")

open(ps_p, "w", encoding="utf-8").write(ps)
PY

echo "=== 2. Rebuild telephony-common.jar ==="
rm -f /root/raphael-oneui9/work/telephony-common_b16.jar
java -Xmx4g -jar "$APKTOOL" b -f "$TEL_OUT" -o /root/raphael-oneui9/work/telephony-common_b16.jar
unzip -l /root/raphael-oneui9/work/telephony-common_b16.jar | grep -E "classes.*\.dex"
cp -f /root/raphael-oneui9/work/telephony-common_b16.jar "$SYS/framework/telephony-common.jar"
rm -f "$SYS/framework/telephony-common.jar.fsv_meta" \
      "$SYS/framework/boot-telephony-common."* \
      "$SYS/framework/arm64/boot-telephony-common."* \
      "$SYS/framework/oat/arm64/telephony-common."*

echo "=== 3. Remove ANR/crasher bloatware & optional Samsung bloat from /system to make room for MiuiCamera ==="
BLOAT_REMOVE=(
  "priv-app/NetworkDiagnostic"
  "priv-app/BeaconManager"
  "priv-app/DiagMonAgent97"
  "priv-app/DeviceDiagnostics"
  "priv-app/FotaAgent"
  "priv-app/WarrantyCare"
  "priv-app/PayNow"
  "priv-app/Moments"
  "priv-app/SpriteWallpaper"
  "priv-app/SmartEye"
  "priv-app/GpuWatchApp"
  "priv-app/MultiControl"
  "priv-app/SamsungCarKeyFw"
  "priv-app/VexScanner"
  "priv-app/KnoxFrameBufferProvider"
  "priv-app/KnoxNetworkFilter"
  "app/SamsungPassAutofill_v1"
  "app/Fast"
  "app/AllShareAware"
  "app/MoccaMobile"
  "app/SmartMirroring"
  "app/MyDevice"
  "app/MotionPhoto"
)
for d in "${BLOAT_REMOVE[@]}"; do
  rm -rf "$SYS/$d"
done

echo "=== 4. Move MiuiCamera from /product/priv-app to /system/priv-app (fixes product-clns-9 JNI namespace!) ==="
if [ -d "$PROD/priv-app/MiuiCamera" ]; then
  rm -rf "$SYS/priv-app/MiuiCamera"
  mv "$PROD/priv-app/MiuiCamera" "$SYS/priv-app/MiuiCamera"
fi
if [ -f "$PROD/etc/permissions/privapp-permissions-miuicamera.xml" ]; then
  mv -f "$PROD/etc/permissions/privapp-permissions-miuicamera.xml" "$SYS/etc/permissions/privapp-permissions-miuicamera.xml"
fi

# Copy all 7 Xiaomi camera JNI/shim .so libraries directly into MiuiCamera/lib/arm64 too
mkdir -p "$SYS/priv-app/MiuiCamera/lib/arm64"
for so in libcamera_algoup_jni.so libcamera_algoup_jni.xiaomi.so libcamera_mianode_jni.so libcamera_mianode_jni.xiaomi.so libgui_shim_miuicamera.so libmicampostproc_client.so vendor.xiaomi.hardware.campostproc@1.0.so; do
  if [ -f "$SYS/lib64/$so" ]; then
    cp -f "$SYS/lib64/$so" "$SYS/priv-app/MiuiCamera/lib/arm64/$so"
  fi
done
rm -rf "$SYS/priv-app/MiuiCamera/oat"

echo "=== 5. Enforce permissions & SELinux xattrs ==="
python3 - <<'PY'
import os

lib_xattr = os.getxattr("/root/raphael-oneui9/work/stage/system/system/lib64/libc++.so", "security.selinux", follow_symlinks=False)
sys_xattr = b"u:object_r:system_file:s0\x00"
print("Using lib_xattr:", lib_xattr, "sys_xattr:", sys_xattr)

single_files = [
    "/root/raphael-oneui9/work/stage/system/system/framework/telephony-common.jar",
    "/root/raphael-oneui9/work/stage/system/system/etc/permissions/privapp-permissions-miuicamera.xml",
]
for p in single_files:
    os.chmod(p, 0o644)
    os.chown(p, 0, 0)
    os.setxattr(p, "security.selinux", sys_xattr, follow_symlinks=False)

cam_root = "/root/raphael-oneui9/work/stage/system/system/priv-app/MiuiCamera"
for root, dirs, files in os.walk(cam_root):
    os.chmod(root, 0o755)
    os.chown(root, 0, 0)
    os.setxattr(root, "security.selinux", sys_xattr, follow_symlinks=False)
    for d in dirs:
        dp = os.path.join(root, d)
        os.chmod(dp, 0o755)
        os.chown(dp, 0, 0)
        os.setxattr(dp, "security.selinux", sys_xattr, follow_symlinks=False)
    for f in files:
        fp = os.path.join(root, f)
        os.chmod(fp, 0o644)
        os.chown(fp, 0, 0)
        xa = lib_xattr if f.endswith(".so") else sys_xattr
        os.setxattr(fp, "security.selinux", xa, follow_symlinks=False)

print("Fixed MiuiCamera & telephony-common permissions/xattrs OK")
PY

echo "=== BUILD 16 PATCHING COMPLETE ==="
