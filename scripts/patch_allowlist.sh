#!/usr/bin/env bash
set -euo pipefail

XML="/root/raphael-oneui9/work/stage/system/system/etc/sysconfig/allowed-system-preload-apps.xml"
BAK="/root/raphael-oneui9/work/b16_bak/allowed-system-preload-apps.xml.bak"

if [ ! -f "$BAK" ]; then
  mkdir -p /root/raphael-oneui9/work/b16_bak
  cp -a "$XML" "$BAK"
fi

if grep -q 'package="com.oneui9.raphael.updater"' "$XML"; then
  echo "Already allowlisted"
else
  sed -i 's|</config>|    <allowed-system-preload package="com.oneui9.raphael.updater"/>\n</config>|' "$XML"
  echo "Added com.oneui9.raphael.updater to allowed-system-preload-apps.xml"
fi

chown 0:0 "$XML"
chmod --reference="$BAK" "$XML"
setfattr -n security.selinux -v "u:object_r:system_file:s0" "$XML"

tail -n 6 "$XML"
getfattr -n security.selinux "$XML"
echo "ALLOWLIST_PATCH=OK"
