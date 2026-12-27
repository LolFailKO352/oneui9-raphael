#!/usr/bin/env bash
set -euo pipefail
bash /mnt/c/Users/Deeemon/raphael-oneui9/scripts/build_updater.sh
bash /mnt/c/Users/Deeemon/raphael-oneui9/scripts/bake_ksun_and_updater.sh
bash /mnt/c/Users/Deeemon/raphael-oneui9/scripts/pack_build16.sh
bash /mnt/c/Users/Deeemon/raphael-oneui9/scripts/build_flashable_zip.sh 2026.12.27
