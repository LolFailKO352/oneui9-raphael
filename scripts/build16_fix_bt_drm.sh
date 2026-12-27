#!/usr/bin/env bash
set -euo pipefail

STAGE="/root/raphael-oneui9/work/stage"
SYS="$STAGE/system/system"
APKTOOL="/root/raphael-oneui9/bin/apktool.jar"
SIGNER="/root/raphael-oneui9/bin/uber-apk-signer.jar"
BAK="/root/raphael-oneui9/work/b16_bak"
WORK="/tmp/bt_apex_work"

mkdir -p "$BAK" "$WORK"
[ -f "$BAK/com.android.bt.apex" ] || cp -a "$SYS/apex/com.android.bt.apex" "$BAK/com.android.bt.apex"
[ -f "$BAK/libsec_wvkprov_serverHal.so" ] || cp -a "$SYS/lib64/libsec_wvkprov_serverHal.so" "$BAK/libsec_wvkprov_serverHal.so"

echo "=== 1. Extract & decompile service-bluetooth.jar from clean backup ==="
rm -rf "$WORK/zip_in" "$WORK/mnt" "$WORK/srv_dec" "$WORK/zip_out"
mkdir -p "$WORK/zip_in" "$WORK/mnt" "$WORK/zip_out"
unzip -q -o "$BAK/com.android.bt.apex" -d "$WORK/zip_in"
cp -f "$WORK/zip_in/apex_payload.img" "$WORK/apex_payload_rw.img"
mount -o ro,loop "$WORK/apex_payload_rw.img" "$WORK/mnt"
cp -f "$WORK/mnt/javalib/service-bluetooth.jar" "$WORK/service-bluetooth_orig.jar"
umount "$WORK/mnt"

java -Xmx2g -jar "$APKTOOL" d -f "$WORK/service-bluetooth_orig.jar" -o "$WORK/srv_dec" >/dev/null

echo "=== 2. Patch BluetoothManagerService.smali (waitForService -> checkService + initSecBluetoothService false when null) ==="
python3 - <<'PY'
p = "/tmp/bt_apex_work/srv_dec/smali/com/android/server/bluetooth/BluetoothManagerService.smali"
s = open(p, encoding="utf-8").read()

t1 = '''    const-string v2, "vendor.samsung.hardware.bluetooth.ISehBluetooth/default"

    invoke-static {v2}, Landroid/os/ServiceManager;->waitForService(Ljava/lang/String;)Landroid/os/IBinder;'''
r1 = '''    const-string v2, "vendor.samsung.hardware.bluetooth.ISehBluetooth/default"

    invoke-static {v2}, Landroid/os/ServiceManager;->checkService(Ljava/lang/String;)Landroid/os/IBinder;'''
assert s.count(t1) == 1, f"t1 count={s.count(t1)}"
s = s.replace(t1, r1, 1)

t2 = '''    :cond_1
    sget-object p0, Lcom/android/server/bluetooth/BluetoothManagerService;->TAG:Ljava/lang/String;

    const-string v0, "BT HIDL & AIDL init Failed"

    invoke-static {p0, v0}, Lcom/android/server/bluetooth/Log;->e(Ljava/lang/String;Ljava/lang/String;)I'''
r2 = '''    :cond_1
    sget-object p0, Lcom/android/server/bluetooth/BluetoothManagerService;->TAG:Ljava/lang/String;

    const-string v0, "BT HIDL & AIDL init Failed"

    invoke-static {p0, v0}, Lcom/android/server/bluetooth/Log;->e(Ljava/lang/String;Ljava/lang/String;)I

    const/4 v1, 0x0'''
assert s.count(t2) == 1, f"t2 count={s.count(t2)}"
s = s.replace(t2, r2, 1)

open(p, "w", encoding="utf-8").write(s)
print("Patched BluetoothManagerService.smali cleanly")
PY

echo "=== 3. Rebuild service-bluetooth.jar with stored uncompressed classes.dex ==="
java -Xmx2g -jar "$APKTOOL" b -f "$WORK/srv_dec" -o "$WORK/service-bluetooth_apktool.jar" >/dev/null
python3 - <<'PY'
import zipfile, shutil
# Preserve original entries if any, ensuring classes*.dex are ZIP_STORED (comp=0) for ART compatibility
zin = zipfile.ZipFile("/tmp/bt_apex_work/service-bluetooth_apktool.jar", "r")
zout = zipfile.ZipFile("/tmp/bt_apex_work/service-bluetooth_patched.jar", "w")
for info in zin.infolist():
    data = zin.read(info.filename)
    comp = zipfile.ZIP_STORED if info.filename.endswith(".dex") else zipfile.ZIP_DEFLATED
    zi = zipfile.ZipInfo(info.filename, date_time=(2009,1,1,0,0,0))
    zi.compress_type = comp
    zout.writestr(zi, data)
zout.close()
zin.close()
PY
unzip -lv "$WORK/service-bluetooth_patched.jar"

echo "=== 4. Expand & update apex_payload_rw.img and re-sign AVB + APK ==="
avbtool erase_footer --image "$WORK/apex_payload_rw.img"
e2fsck -fy -E unshare_blocks "$WORK/apex_payload_rw.img" || true
tune2fs -O ^read-only "$WORK/apex_payload_rw.img" >/dev/null 2>&1 || true
truncate -s +2M "$WORK/apex_payload_rw.img"
resize2fs "$WORK/apex_payload_rw.img"
e2fsck -fy "$WORK/apex_payload_rw.img"

mount -o rw,loop "$WORK/apex_payload_rw.img" "$WORK/mnt"
cp -f "$WORK/service-bluetooth_patched.jar" "$WORK/mnt/javalib/service-bluetooth.jar"
chmod 0644 "$WORK/mnt/javalib/service-bluetooth.jar"
chown 1000:1000 "$WORK/mnt/javalib/service-bluetooth.jar"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$WORK/mnt/javalib/service-bluetooth.jar"
ls -la "$WORK/mnt/javalib/service-bluetooth.jar"
getfattr -d -m - "$WORK/mnt/javalib/service-bluetooth.jar"
umount "$WORK/mnt"
e2fsck -fy "$WORK/apex_payload_rw.img"

[ -f "$WORK/apex_key.pem" ] || openssl genrsa -out "$WORK/apex_key.pem" 4096
avbtool add_hashtree_footer \
  --hash_algorithm sha256 \
  --algorithm SHA256_RSA4096 \
  --key "$WORK/apex_key.pem" \
  --prop "apex.key:com.android.bt" \
  --do_not_generate_fec \
  --image "$WORK/apex_payload_rw.img"
avbtool extract_public_key --key "$WORK/apex_key.pem" --output "$WORK/apex_pubkey"
avbtool verify_image --image "$WORK/apex_payload_rw.img" --key "$WORK/apex_key.pem"
PUB_SHA=$(sha1sum "$WORK/apex_pubkey" | awk '{print $1}')
IMG_SHA=$(avbtool info_image --image "$WORK/apex_payload_rw.img" | awk '/Public key \(sha1\):/{print $4}')
test "$PUB_SHA" = "$IMG_SHA" && echo "AVB_PUBKEY_MATCH=$PUB_SHA"

python3 - <<'PY'
import zipfile, struct, os

work = "/tmp/bt_apex_work"
zin = zipfile.ZipFile(f"{work}/zip_in", "r") if os.path.isfile(f"{work}/zip_in") else None
out_path = f"{work}/com.android.bt_unsigned.apk"

# Replace payload & pubkey
entries_stored = [
    ("apex_payload.img", f"{work}/apex_payload_rw.img"),
    ("apex_pubkey", f"{work}/apex_pubkey"),
    ("assets/NOTICE.html.gz", f"{work}/zip_in/assets/NOTICE.html.gz"),
    ("resources.arsc", f"{work}/zip_in/resources.arsc"),
]
entries_deflated = [
    ("AndroidManifest.xml", f"{work}/zip_in/AndroidManifest.xml"),
    ("apex_build_info.pb", f"{work}/zip_in/apex_build_info.pb"),
    ("apex_manifest.pb", f"{work}/zip_in/apex_manifest.pb"),
]

# Build stored entries first with exact 4096-byte local data offset alignment via ZIP extra field
with zipfile.ZipFile(out_path, "w") as zf:
    pass

# Write manually with zipfile using pre-calculated extra padding
# Actually Python zipfile writes LFH = 30 + len(name) + len(extra), starting at fp.tell()
with open(out_path, "wb") as fp:
    with zipfile.ZipFile(fp, "w") as zf:
        for arcname, src in entries_stored:
            data = open(src, "rb").read()
            cur_off = fp.tell()
            base_end = cur_off + 30 + len(arcname.encode("utf-8"))
            pad = (4096 - (base_end % 4096)) % 4096
            if pad and pad < 4:
                pad += 4096
            extra = b"\x00" * pad
            zi = zipfile.ZipInfo(arcname, date_time=(2009,1,1,0,0,0))
            zi.compress_type = zipfile.ZIP_STORED
            zi.extra = extra
            zf.writestr(zi, data)
        for arcname, src in entries_deflated:
            data = open(src, "rb").read()
            zi = zipfile.ZipInfo(arcname, date_time=(2009,1,1,0,0,0))
            zi.compress_type = zipfile.ZIP_DEFLATED
            zf.writestr(zi, data)
PY

java -Xmx1g -jar "$SIGNER" -a "$WORK/com.android.bt_unsigned.apk" --allowResign --skipZipAlign --overwrite
mv -f "$WORK/com.android.bt_unsigned.apk" "$WORK/com.android.bt_patched.apex"

echo "=== 5. Verify signed com.android.bt_patched.apex 4096-byte data alignment ==="
python3 - <<'PY'
import zipfile, struct
p = "/tmp/bt_apex_work/com.android.bt_patched.apex"
with open(p, "rb") as f:
    zf = zipfile.ZipFile(f, "r")
    for info in zf.infolist():
        f.seek(info.header_offset)
        hdr = f.read(30)
        sig, ver, flag, comp, mt, md, crc, csz, usz, nlen, elen = struct.unpack("<IHHHHHIIIHH", hdr)
        data_off = info.header_offset + 30 + nlen + elen
        print(f"{info.filename:32s} data_off={data_off} (%4096={data_off%4096}) comp={comp} size={usz}")
        if comp == 0:
            assert data_off % 4096 == 0, f"{info.filename} NOT 4096 aligned!"
PY

echo "=== 6. Install patched com.android.bt.apex & remove stale ART/OAT caches ==="
cp -f "$WORK/com.android.bt_patched.apex" "$SYS/apex/com.android.bt.apex"
chmod 0644 "$SYS/apex/com.android.bt.apex"
chown 0:0 "$SYS/apex/com.android.bt.apex"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$SYS/apex/com.android.bt.apex"
rm -f "$SYS/apex/com.android.bt.apex.fsv_meta" \
      "$SYS/framework/oat/arm64/apex@com.android.bt@javalib@service-bluetooth.jar@classes."*

echo "=== 7. Patch libsec_wvkprov_serverHal.so & remove BluetoothAgent ANR APK ==="
cp -f "$BAK/libsec_wvkprov_serverHal.so" "$SYS/lib64/libsec_wvkprov_serverHal.so"
python3 - <<'PY'
p = "/root/raphael-oneui9/work/stage/system/system/lib64/libsec_wvkprov_serverHal.so"
b = bytearray(open(p, "rb").read())
assert b[0x48ac:0x48b0] == bytes.fromhex("03020094"), f"unexpected bytes: {b[0x48ac:0x48b0].hex()}"
b[0x48ac:0x48b0] = bytes.fromhex("000080d2")  # mov x0, #0
open(p, "wb").write(b)
print("Patched libsec_wvkprov_serverHal.so @ 0x48ac -> mov x0, #0")
PY
chmod 0644 "$SYS/lib64/libsec_wvkprov_serverHal.so"
chown 0:0 "$SYS/lib64/libsec_wvkprov_serverHal.so"
setfattr -n security.selinux -v "u:object_r:system_lib_file:s0" "$SYS/lib64/libsec_wvkprov_serverHal.so"
rm -f "$SYS/lib64/libsec_wvkprov_serverHal.so.fsv_meta"

rm -rf "$SYS/app/BluetoothAgent"

echo "=== DONE build16_fix_bt_drm.sh ==="
