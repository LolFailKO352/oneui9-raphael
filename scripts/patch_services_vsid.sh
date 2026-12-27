#!/usr/bin/env bash
set -euo pipefail

WORK="/tmp/srv_audio_work"
BAK="/root/raphael-oneui9/work/b16_bak"
STAGE="/root/raphael-oneui9/work/stage/system/system"
APKTOOL="/root/raphael-oneui9/bin/apktool.jar"

echo "=== 1. Patch AudioService.smali (send QTI VOICEMMODE1_VSID=0x11C05000=297816064 on IN_CALL/NORMAL) ==="
# Restore clean AudioService.smali from fresh copy if re-run
python3 - <<'PY'
p = "/tmp/srv_audio_work/smali/com/android/server/audio/AudioService.smali"
s = open(p, encoding="utf-8").read()

target = """    :cond_c
    iget-object v3, v0, Lcom/android/server/audio/AudioService;->mAudioSystem:Lcom/android/server/audio/AudioSystemAdapter;

    invoke-virtual {v3}, Lcom/android/server/audio/AudioSystemAdapter;->invalidateRoutingCache()V

    invoke-static {v6, v13}, Landroid/media/AudioSystem;->setPhoneState(II)I"""

replacement = """    :cond_c
    iget-object v3, v0, Lcom/android/server/audio/AudioService;->mAudioSystem:Lcom/android/server/audio/AudioSystemAdapter;

    invoke-virtual {v3}, Lcom/android/server/audio/AudioSystemAdapter;->invalidateRoutingCache()V

    const/4 v3, 0x2

    if-ne v6, v3, :cond_qti_chk0

    const-string v3, "vsid=297816064;call_state=2"

    invoke-static {v3}, Landroid/media/AudioSystem;->setParameters(Ljava/lang/String;)I

    goto :cond_qti_done

    :cond_qti_chk0
    if-nez v6, :cond_qti_done

    const-string v3, "vsid=297816064;call_state=1"

    invoke-static {v3}, Landroid/media/AudioSystem;->setParameters(Ljava/lang/String;)I

    :cond_qti_done
    invoke-static {v6, v13}, Landroid/media/AudioSystem;->setPhoneState(II)I"""

if "vsid=297816064;call_state=2" in s:
    print("AudioService.smali already patched")
else:
    assert s.count(target) == 1, f"target count={s.count(target)}"
    assert "cond_qti_chk0" not in s and "cond_qti_done" not in s
    s = s.replace(target, replacement, 1)
    open(p, "w", encoding="utf-8").write(s)
    print("Patched AudioService.smali cleanly!")
PY

echo "=== 2. Rebuild services.jar via apktool & replace ONLY classes.dex (ZIP_STORED) ==="
[ -d "$WORK/dec/smali" ] || mv "$WORK/smali" "$WORK/dec/smali"
java -Xmx3g -jar "$APKTOOL" b -f "$WORK/dec" -o "$WORK/services_apktool.jar" >/dev/null

python3 - <<'PY'
import zipfile

orig = "/root/raphael-oneui9/work/b16_bak/services.jar"
built = "/tmp/srv_audio_work/services_apktool.jar"
out = "/tmp/srv_audio_work/services_patched.jar"

new_dex = zipfile.ZipFile(built, "r").read("classes.dex")
zin = zipfile.ZipFile(orig, "r")
zout = zipfile.ZipFile(out, "w")

for info in zin.infolist():
    data = new_dex if info.filename == "classes.dex" else zin.read(info.filename)
    zi = zipfile.ZipInfo(info.filename, date_time=(2009, 1, 1, 0, 0, 0))
    zi.compress_type = zipfile.ZIP_STORED if info.filename.endswith(".dex") else info.compress_type
    zi.external_attr = info.external_attr
    zout.writestr(zi, data)

zout.close()
zin.close()
print("Built", out)
PY

unzip -lv "$WORK/services_patched.jar" | head -n 10

echo "=== 3. Install patched services.jar & clean stale fsv_meta ==="
cp -f "$WORK/services_patched.jar" "$STAGE/framework/services.jar"
chmod 0644 "$STAGE/framework/services.jar"
chown 0:0 "$STAGE/framework/services.jar"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$STAGE/framework/services.jar"
rm -f "$STAGE/framework/services.jar.fsv_meta"

echo "=== 4. Restore vendor.audio.feature.multi_voice_session.enable=true (remove false override) in init.raphael_color.rc ==="
RC="$STAGE/etc/init/init.raphael_color.rc"
cat > "$RC" <<'EOF'
# Raphael (SM8150) One UI 9 runtime overrides:
# Enforce vivid OLED color calibration after load_persist_props overrides build.prop.
# Note: multi_voice_session stays enabled (vendor default = true) because vendor mixer
# paths only define voicemmode1-call (VSID 0x11C05000), driven by patched AudioService.
on early-boot
    setprop persist.sys.sf.color_mode 0
    setprop persist.sys.sf.native_mode 2
    setprop persist.sys.sf.color_saturation 1.18

on boot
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

echo "=== DONE patch_services_vsid.sh ==="
