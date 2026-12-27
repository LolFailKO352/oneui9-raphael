#!/usr/bin/env bash
set -euo pipefail

STAGE="/root/raphael-oneui9/work/stage/system/system"

echo "=== 1. Update init.raphael_color.rc -> enforce single-session voice call + OLED color calibration ==="
RC="$STAGE/etc/init/init.raphael_color.rc"
cat > "$RC" <<'EOF'
# Raphael (SM8150) One UI 9 runtime overrides:
# 1) Disable Qualcomm multi_voice_session so audio.primary.msmnile.so starts
#    USECASE_VOICE_CALL (VSID 0x10C01000) directly on AUDIO_MODE_IN_CALL
#    without requiring proprietary vsid/call_state params absent in Samsung Telecom.
# 2) Enforce vivid OLED color calibration after load_persist_props overrides build.prop.
on post-fs
    setprop vendor.audio.feature.multi_voice_session.enable false

on post-fs-data
    setprop vendor.audio.feature.multi_voice_session.enable false

on early-boot
    setprop vendor.audio.feature.multi_voice_session.enable false
    setprop persist.sys.sf.color_mode 0
    setprop persist.sys.sf.native_mode 2
    setprop persist.sys.sf.color_saturation 1.18

on boot
    setprop vendor.audio.feature.multi_voice_session.enable false
    setprop persist.sys.sf.color_mode 0
    setprop persist.sys.sf.native_mode 2
    setprop persist.sys.sf.color_saturation 1.18

on property:sys.boot_completed=1
    setprop persist.sys.sf.color_mode 0
    setprop persist.sys.sf.native_mode 2
    setprop persist.sys.sf.color_saturation 1.18
EOF
chmod 0644 "$RC"
chown 0:0 "$RC"
chcon --reference="$STAGE/etc/init/init.sysfw.rc" "$RC" 2>/dev/null || setfattr -n security.selinux -v "u:object_r:system_file:s0" "$RC"

echo "=== 2. Add Built-In Mic & Built-In Back Mic to primary input route ==="
python3 - <<'PY'
p = "/root/raphael-oneui9/work/stage/system/system/etc/audio_policy_configuration_sec.xml"
s = open(p, encoding="utf-8").read()
old = '                <route type="mix" sink="primary input"\n                       sources="Wired Headset Mic,BT SCO Headset Mic,FM Tuner,USB Device In,USB Headset In,Telephony Rx"/>'
new = '                <route type="mix" sink="primary input"\n                       sources="Built-In Mic,Built-In Back Mic,Wired Headset Mic,BT SCO Headset Mic,FM Tuner,USB Device In,USB Headset In,Telephony Rx"/>'
if new in s:
    print("primary input already has Built-In Mic")
else:
    assert s.count(old) == 1, f"expected 1 primary input route, got {s.count(old)}"
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8").write(s)
    print("Patched primary input route to include Built-In Mic & Built-In Back Mic")
PY

echo "=== 3. Tune MULTI_MIC=2 in floating_feature.xml (raphael has 2 mics) ==="
python3 - <<'PY'
p = "/root/raphael-oneui9/work/stage/system/system/etc/floating_feature.xml"
s = open(p, encoding="utf-8").read()
old = "<SEC_FLOATING_FEATURE_AUDIO_CONFIG_MULTI_MIC>3</SEC_FLOATING_FEATURE_AUDIO_CONFIG_MULTI_MIC>"
new = "<SEC_FLOATING_FEATURE_AUDIO_CONFIG_MULTI_MIC>2</SEC_FLOATING_FEATURE_AUDIO_CONFIG_MULTI_MIC>"
if old in s:
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8").write(s)
    print("Patched MULTI_MIC 3 -> 2")
elif new in s:
    print("MULTI_MIC already 2")
else:
    raise RuntimeError("MULTI_MIC tag not found")
PY

echo "=== DONE patch_incall_audio_and_color.sh ==="
