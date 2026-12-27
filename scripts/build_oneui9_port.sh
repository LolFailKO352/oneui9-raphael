#!/usr/bin/env bash
set -euo pipefail

SRC_FS="/root/raphael-oneui9/work/fs"
STAGE="/root/raphael-oneui9/work/stage"
EXT="/mnt/c/Users/Deeemon/raphael-oneui9/raphael_extras"
OUT_LOCAL="/root/raphael-oneui9/out"
OUT_WIN="/mnt/c/Users/Deeemon/raphael-oneui9/out"

mkdir -p "$OUT_LOCAL" "$OUT_WIN"
rm -rf "$STAGE"
mkdir -p "$STAGE"

echo "=== 1. STAGING COPY (PRESERVING PERMS/SYMLINKS/XATTRS) ==="
cp -a "$SRC_FS/system" "$STAGE/system"
cp -a "$SRC_FS/system_ext" "$STAGE/system_ext"
cp -a "$SRC_FS/product" "$STAGE/product"

SYS="$STAGE/system/system"
SYSEXT="$STAGE/system_ext"
PROD="$STAGE/product"

echo "=== 2. SURGICAL DEBLOAT (S26-ONLY / BLOAT / NPU / KNOX / TTS / GOOGLE BLOAT) ==="
# System priv-app safe removals (keeping Settings, SystemUI, TouchWizHome, Gallery, MyFiles, Routines, AOD, Contacts, Dialer, InCallUI, TelephonyUI, ThemeStore, SmartManager, Accessibility, etc.)
SYS_PRIV_REMOVE=(
  SamsungCamera
  SamsungSmartSuggestions
  MediaSearch
  OneDrive_Samsung_v3
  Bixby
  SamsungIntelliVoiceServices
  YourPhone_P1_5
  AREmoji
  AREmojiEditor
  DressRoom
  SamsungPass
  SamsungPassAutofill_v1
  SamsungAiCore
  BudsUniteManager
  KmxService
  AIOSKernelService
  Crane
  SingleTakeService
  DigitalKey
  StickerFaceARAvatar
  BixbyInterpreter
  IpsGeofence
  HashTagService
  RubinVersion38
  AirCommand
  CallAssistant
  KnoxZtFramework
  KnoxNeuralNetworkRuntime
  SecureFolder
  Fmm
  SamsungBilling
  SmartThingsKit
  LiveEffectService
  PhotoRemasterService
  PhotoEditor_AIFull
  SamsungCloudClient
  DynamicLockscreen
  GalaxyApps_OPEN
  CallBGProvider
  DigitalWellbeing
  SamsungCoreServices
  SamsungExperienceService
  AuthFramework
  KLMSAgent
  KnoxCore
  KnoxGuard
  KnoxPushManager
  KnoxVpnPacProcessor
  SPPPushClient
  SmartSwitchAgent
  SmartSwitchAssistant
  SamsungVideoPlayer
  Tips
  Upday
)
for app in "${SYS_PRIV_REMOVE[@]}"; do
  rm -rf "$SYS/priv-app/$app"
done

# System app safe removals
SYS_APP_REMOVE=(
  OCRDataProvider
  BixbyWakeup
  SketchBook
  TalkBack
  VideoEditorLite_Dream_N
  SamsungTTS
  SmartManager_v6_DeviceSecurity
  WifiIntelligence
  LiveTranscribe
  StickerCenter
  VisionIntelligence3.7
  BlockchainBasicKit
  ParentalCare
  MdecService
  VideoTrimmer
  VoiceAccess
  BGMProvider
  DrivingPlus
  FacAtFunction
  FBAppManager_NS
  Facebook_stub
  Netflix_stub
  Spotify_stub
  SamsungCalendar
  SBrowser
  Notes40
  ARZone
  ARCanvas
  AvatarEmojiCreator
  BixbyVisionFramework3.5
  DeXonPC
  DexSystemUI
  KnoxAttestationAgent
  KnoxEnrollmentService
  UniversalMDMClient
  MDMApp
  SecurityLogAgent
  SilentLog
  WebManual
  KidsHome_Installer
  LinkToWindowsService
)
for app in "${SYS_APP_REMOVE[@]}"; do
  rm -rf "$SYS/app/$app"
done
# Remove all huge multi-language SamsungTTSVoice_* packages
rm -rf "$SYS"/app/SamsungTTSVoice_*

# Remove S26 Ultra camera NPU/tuning data & SAIV NPU models (not usable on SM8150)
rm -rf "$SYS/cameradata" "$SYS/saiv" "$SYS/etc/mediacontextanalyzer"
rm -rf "$SYS/apex/com.samsung.android.mediacontextanalyzer_signed.apex"

# Product bloat removals (KEEPING GmsCore, Phonesky Play Store, WebViewGoogle64, TrichromeLibrary64, GoogleRestore, overlays)
PROD_APP_REMOVE=(
  Gmail2
  Maps
  YouTube
  Duo
  SpeechServicesByGoogle
  Chrome64
  GoogleLocationHistory
  AssistantShell
  Photos
  Drive
  Videos
  Music2
  CalendarGooglePrebuilt
)
PROD_PRIV_REMOVE=(
  Velvet
  Messages
  AndroidSystemIntelligence
  PrivateComputeServices
  FamilyLinkParentalControls
  AiWallpaper
  Turbo
  Wellbeing
)
for app in "${PROD_APP_REMOVE[@]}"; do
  rm -rf "$PROD/app/$app"
done
for app in "${PROD_PRIV_REMOVE[@]}"; do
  rm -rf "$PROD/priv-app/$app"
done

echo "=== 3. EMBED EUX OPTICS DIRECTLY INTO /optics (NO SEPARATE OPTICS PARTITION ON RAPHAEL) ==="
mkdir -p "$STAGE/system/optics/configs/carriers/single"
if [ -d "$SRC_FS/optics/configs/carriers/single/EUX" ]; then
  cp -a "$SRC_FS/optics/configs/carriers/single/EUX" "$STAGE/system/optics/configs/carriers/single/"
fi
# Copy any top-level optics files (e.g. omc.info / build.prop)
for f in "$SRC_FS/optics"/*; do
  [ -f "$f" ] && cp -a "$f" "$STAGE/system/optics/"
done

echo "=== 4. INTEGRATE LEICA CAMERA 5.3 (WITH ONE UI 9 SAMSUNG CAMERA ICON) ==="
mkdir -p "$PROD/priv-app/MiuiCamera"
cp -a "$EXT/camera/MiuiCamera/"* "$PROD/priv-app/MiuiCamera/"
# Replace MiuiCamera.apk with our Samsung-icon-patched v3-signed APK!
cp -f /root/raphael-oneui9/work/MiuiCamera_SamsungIcon.apk "$PROD/priv-app/MiuiCamera/MiuiCamera.apk"
chmod 0644 "$PROD/priv-app/MiuiCamera/MiuiCamera.apk"
# Remove stale oat/odex if any so ART dexopts cleanly for our re-signed APK
rm -rf "$PROD/priv-app/MiuiCamera/oat"

# CameraMind & CameraTools_beta
mkdir -p "$SYSEXT/app/CameraMind" "$PROD/app/CameraTools_beta"
cp -a "$EXT/camera/CameraMind/"* "$SYSEXT/app/CameraMind/"
cp -a "$EXT/camera/CameraTools_beta/"* "$PROD/app/CameraTools_beta/"

# Permissions XML
mkdir -p "$PROD/etc/permissions"
cp -f "$EXT/camera/etc/privapp-permissions-miuicamera.xml" "$PROD/etc/permissions/"
chmod 0644 "$PROD/etc/permissions/privapp-permissions-miuicamera.xml"

# Leica Camera shims in /system/lib64
for lib in "$EXT/camera/lib64"/*.so; do
  cp -f "$lib" "$SYS/lib64/"
  chmod 0644 "$SYS/lib64/$(basename "$lib")"
done

echo "=== 5. INTEGRATE POP-UP CAMERA DAEMON ==="
mkdir -p "$SYSEXT/framework" "$SYSEXT/etc/init"
cp -f "$EXT/popupcamera.jar" "$SYSEXT/framework/popupcamera.jar"
chmod 0644 "$SYSEXT/framework/popupcamera.jar"
tr -d '\r' < "$EXT/popupcamera.rc" > "$SYSEXT/etc/init/popupcamera.rc"
chmod 0644 "$SYSEXT/etc/init/popupcamera.rc"

# Ensure android.hidl.base-V1.0-java.jar and manager exist in /system/framework
for jar in android.hidl.base-V1.0-java.jar android.hidl.manager-V1.0-java.jar; do
  if [ ! -f "$SYS/framework/$jar" ] && [ -f "$EXT/$jar" ]; then
    cp -f "$EXT/$jar" "$SYS/framework/$jar"
    chmod 0644 "$SYS/framework/$jar"
  fi
done

echo "=== 6. INTEGRATE FOD FIX (VOXYL-FOD + FOD_LIGHTD) ==="
cp -f "$EXT/voxyl-fod" "$SYS/bin/voxyl-fod"
cp -f "$EXT/voxyl-fodctl" "$SYS/bin/voxyl-fodctl"
cp -f "$EXT/fod_lightd" "$SYS/bin/fod_lightd"
chmod 0755 "$SYS/bin/voxyl-fod" "$SYS/bin/voxyl-fodctl" "$SYS/bin/fod_lightd"
cp -f "$EXT/voxyl-fod.jar" "$SYS/framework/voxyl-fod.jar"
chmod 0644 "$SYS/framework/voxyl-fod.jar"
tr -d '\r' < "$EXT/voxyl-fod.rc" > "$SYS/etc/init/voxyl-fod.rc"
chmod 0644 "$SYS/etc/init/voxyl-fod.rc"

echo "=== 7. PATCH NON-SAMSUNG BOOT HAZARDS (VINTF, INIT, FLOATING_FEATURE, PROPS, ADB) ==="
# 7a. Mark ALL vendor.samsung.* HALs in VINTF compatibility matrices as optional="true"
python3 - <<'PY'
import glob, xml.etree.ElementTree as ET

for path in sorted(glob.glob("/root/raphael-oneui9/work/stage/system/system/etc/vintf/compatibility_matrix*.xml")):
    tree = ET.parse(path)
    root = tree.getroot()
    changed = 0
    for hal in root.findall("hal"):
        name = hal.findtext("name", "")
        if ("samsung" in name or "sec." in name) and hal.get("optional") != "true":
            hal.set("optional", "true")
            changed += 1
    if changed:
        tree.write(path, encoding="utf-8", xml_declaration=True)
        print(f"Patched {changed} Samsung HALs -> optional=true in {path}")
PY

# 7b. Disable crashy Samsung-hardware-only init services
for rc in \
  sem_early.rc \
  samsung_pass_authenticator_service.rc \
  vendor.samsung.frameworks.security.dsms-service-lazy.rc \
  dsms.rc \
  init.nfc.samsung.rc \
  sec_pdp.rc \
  ngk_security_audit_common.rc \
  init.rilchip.qcom.rc; do
  rm -f "$SYS/etc/init/$rc"
done

# 7c. Symlink init.zygote64_32.rc -> init.zygote64.rc just in case
if [ ! -e "$SYS/etc/init/hw/init.zygote64_32.rc" ]; then
  ln -s init.zygote64.rc "$SYS/etc/init/hw/init.zygote64_32.rc"
fi

# 7d. Patch Samsung floating_feature.xml for Raphael (Optical FOD, 60Hz FHD+, No S-Pen, No Privacy Display, Keep Blur!)
python3 - <<'PY'
import re
p = "/root/raphael-oneui9/work/stage/system/system/etc/floating_feature.xml"
s = open(p, encoding="utf-8").read()

replacements = {
    "SEC_FLOATING_FEATURE_BIOAUTH_CONFIG_FINGERPRINT_FEATURES": "optical_display_phone",
    "SEC_FLOATING_FEATURE_LCD_CONFIG_HFR_MODE": "0",
    "SEC_FLOATING_FEATURE_LCD_CONFIG_HFR_DEFAULT_REFRESH_RATE": "60",
    "SEC_FLOATING_FEATURE_LCD_CONFIG_HFR_SUPPORTED_REFRESH_RATE": "60",
    "SEC_FLOATING_FEATURE_LCD_CONFIG_PRIVACY_DISPLAY": "0",
    "SEC_FLOATING_FEATURE_LCD_CONFIG_AOD_REFRESH_RATE": "0",
    "SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_SPEN_VERSION": "0",
    "SEC_FLOATING_FEATURE_COMMON_SUPPORT_KNOX_DESKTOP": "FALSE",
    "SEC_FLOATING_FEATURE_KNOX_SUPPORT_MDM": "FALSE",
    "SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_CAPTURED_BLUR": "TRUE",
    "SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_PARTIAL_BLUR": "TRUE",
}
for tag, val in replacements.items():
    pat = rf"<{tag}>.*?</{tag}>"
    if re.search(pat, s):
        s = re.sub(pat, f"<{tag}>{val}</{tag}>", s)
        print(f"floating_feature: {tag} -> {val}")

# Remove WQHD dynamic resolution switcher (raphael is native 1080x2340 FHD+)
s = re.sub(r"\s*<SEC_FLOATING_FEATURE_COMMON_CONFIG_DYN_RESOLUTION_CONTROL>.*?</SEC_FLOATING_FEATURE_COMMON_CONFIG_DYN_RESOLUTION_CONTROL>", "", s)
open(p, "w", encoding="utf-8").write(s)
PY

# 7e. Update Samsung lcd_density.txt to 420
if [ -f "$SYS/media/lcd_density.txt" ]; then
  echo "420" > "$SYS/media/lcd_density.txt"
fi

# 7f. Inject host PC ADB public key so ADB authorizes immediately on first boot!
mkdir -p "$PROD/etc/security"
if [ -f /mnt/c/Users/Deeemon/.android/adbkey.pub ]; then
  cp -f /mnt/c/Users/Deeemon/.android/adbkey.pub "$PROD/etc/security/adb_keys"
  chmod 0644 "$PROD/etc/security/adb_keys"
fi

# 7g. Append Raphael One UI 9 port properties to system/build.prop
cat <<'EOF' >> "$SYS/build.prop"

# === RAPHAEL ONE UI 9 PORT OVERRIDES ===
ro.sf.lcd_density=420
ro.csc.sales_code=EUX
ro.csc.country_code=Czech
ro.csc.countryiso_code=CZ
persist.omc.sales_code=EUX
ro.boot.warranty_bit=0
ro.warranty_bit=0
ro.config.knox=0
ro.security.vaultkeeper.feature=0
ro.security.keystore.keytype=

# Native USB Webcam (UVC) + First-boot ADB Debugging
ro.usb.uvc.enabled=true
persist.sys.usb.config=mtp,adb
ro.adb.secure=0

# Leica Camera 5.3 Multi-lens & Pop-up Camera
persist.vendor.camera.privapp.list=org.codeaurora.snapcam,com.android.camera
vendor.camera.aux.packagelist=org.codeaurora.snapcam,com.android.camera,com.xiaomi.cameratools
ro.com.google.lens.oem_camera_package=com.android.camera

# Raphael Goodix Optical FOD + voxyl-fod + fod_lightd
ro.hardware.fp.udfps=true
debug.voxyl.fod_enabled=1
debug.nyako.fod=1
debug.nyako.fod_background=0
debug.nyako.fod_location=540,314
persist.nyako.fod_color=0.0,1.0,0.6
persist.nyako.fod_default=3
persist.vendor.sys.fp.fod.location.X_Y=445,1931
persist.vendor.sys.fp.fod.size.width_height=190,190
persist.vendor.sys.fp.vendor=goodix_fod
sys.touch.fod_en.enable=1
EOF

# 7h. Append SELinux file contexts for our added binaries/dirs
cat <<'EOF' >> "$SYS/etc/selinux/plat_file_contexts"

# Raphael One UI 9 extras
/system/bin/voxyl-fod           u:object_r:system_file:s0
/system/bin/voxyl-fodctl        u:object_r:system_file:s0
/system/bin/fod_lightd          u:object_r:system_file:s0
/system/framework/voxyl-fod\.jar u:object_r:system_file:s0
/optics(/.*)?                   u:object_r:system_file:s0
EOF

cat <<'EOF' >> "$SYSEXT/etc/selinux/system_ext_file_contexts"

# Raphael pop-up camera daemon
/system_ext/framework/popupcamera\.jar u:object_r:system_file:s0
/system_ext/etc/init/popupcamera\.rc   u:object_r:system_file:s0
EOF

echo "=== 8. STAGED UNCOMPRESSED SIZES (AFTER DEBLOAT + EXTRAS) ==="
du -sh "$STAGE/system" "$STAGE/system_ext" "$STAGE/product"

echo "=== 9. REPACKING EROFS IMAGES (-zlz4hc,12 FOR LINUX 4.14 EROFS COMPATIBILITY) ==="
# Note: Build unified file_contexts so mkfs.erofs labels every file accurately!
cat \
  "$SYS/etc/selinux/plat_file_contexts" \
  "$SYSEXT/etc/selinux/system_ext_file_contexts" \
  "$PROD/etc/selinux/product_file_contexts" \
  > /tmp/merged_file_contexts

mkfs.erofs -zlz4hc,12 -T 1230768000 \
  --mount-point=/ \
  --file-contexts=/tmp/merged_file_contexts \
  "$OUT_LOCAL/system.img" "$STAGE/system"

mkfs.erofs -zlz4hc,12 -T 1230768000 \
  --mount-point=/system_ext \
  --file-contexts=/tmp/merged_file_contexts \
  "$OUT_LOCAL/system_ext.img" "$STAGE/system_ext"

mkfs.erofs -zlz4hc,12 -T 1230768000 \
  --mount-point=/product \
  --file-contexts=/tmp/merged_file_contexts \
  "$OUT_LOCAL/product.img" "$STAGE/product"

echo "=== 10. VERIFYING EROFS INTEGRITY ==="
fsck.erofs "$OUT_LOCAL/system.img"
fsck.erofs "$OUT_LOCAL/system_ext.img"
fsck.erofs "$OUT_LOCAL/product.img"

echo "=== 11. SIZE BUDGET CHECK (RAPHAEL 6.0 GiB RETROFITTED SUPER, ~5.40 GiB AVAILABLE) ==="
ls -lh "$OUT_LOCAL/system.img" "$OUT_LOCAL/system_ext.img" "$OUT_LOCAL/product.img"
TOTAL_BYTES=$(stat -c %s "$OUT_LOCAL/system.img" "$OUT_LOCAL/system_ext.img" "$OUT_LOCAL/product.img" | awk '{s+=$1} END {print s}')
TOTAL_GIB=$(awk "BEGIN {printf \"%.2f\", $TOTAL_BYTES / 1073741824}")
echo "TOTAL EROFS (system + system_ext + product): ${TOTAL_GIB} GiB (${TOTAL_BYTES} bytes)"
echo "AVAILABLE BUDGET ON RAPHAEL SUPER (6.00 GiB - 0.55 GiB vendor/odm): ~5.45 GiB"

if [ "$TOTAL_BYTES" -gt 5750000000 ]; then
  echo "WARNING: Total size exceeds 5.35 GiB safe limit! Need slightly more debloat!"
  exit 2
fi

echo "=== 12. COPYING FINISHED IMAGES TO WINDOWS OUTPUT FOLDER ==="
cp -f "$OUT_LOCAL/system.img" "$OUT_WIN/system.img"
cp -f "$OUT_LOCAL/system_ext.img" "$OUT_WIN/system_ext.img"
cp -f "$OUT_LOCAL/product.img" "$OUT_WIN/product.img"
ls -lh "$OUT_WIN"
