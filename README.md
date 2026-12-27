# One UI 9.0 (`SM-S948B` / Android 17) for Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael`)

Experimental port of **Samsung One UI 9.0 (Android 17, SDK 37, Galaxy S26 Ultra `SM-S948B` EUX)** for **Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael`, SM8150)**, running over untouched stock `vendor`/`odm` partitions with a custom **Linux 4.14.357 (KernelSU-Next + SuSFS + UVC webcam + NFLOG)** kernel.

> **Note:** `raphael` uses retrofitted dynamic partitions (`ro.boot.super_partition=system`).

## Verified Feature Status (Build #16 / `2026.12.27`)
- **Boot & Long-Term Stability:** Boots in ~26–32 s; verified **9h 25m+ continuous uptime** with load average `0.64`, zero Watchdog soft-reboots, and zero ANRs.
- **Settings:** Tested Settings sub-menus (`SETTINGS`, `WIFI`, `BLUETOOTH`, `SECURITY`, `DEVICE_INFO`) open cleanly without crashes or freezes.
- **Audio (Fixed in `2026.12.27`):** Restored `/system/etc/audio_policy_configuration_sec.xml` (Samsung One UI 9's `libaudiopolicycomponents.so` ignores plain `audio_policy_configuration.xml` and had fallen back to `AudioPolicyConfig::setDefault` at `44100 Hz PCM_16_BIT` with Speaker only). Now verified on-device at native **`48000 Hz PCM_24_BIT_PACKED`** with **`Primary Output`**, **`Deep Buffer`**, **`Earpiece`**, **`Speaker`**, and **`BT A2DP`** routes, zero underruns on primary/deep_buffer, `mDsEnable=0`, `mDlbGameEnable=0`, `DUAL_SPEAKER=FALSE`, and `ro.audio.spatializer_enabled=false`.
- **Display:** `1080x2340 @ 420 dpi`.
- **Camera & Pop-up Front Camera:** Leica Camera (`com.android.camera`) with the Samsung Camera icon lives in `/system/priv-app/MiuiCamera` with 7 Xiaomi `.so` libraries (`CAMERA_RUNNING=OK`); `PopupCameraDaemon` running.
- **Optical FOD:** Aligned to hardware coordinates `Rect(445, 1931 - 634, 2120)` (`190x190`), `fod_lightd` running, `HAL deaths: 0`.
- **USB Webcam Support:** Custom kernel `4.14.357-KSUN-SuSFS-UVC-NFLOG` with UVC webcam gadget support (`/dev/video*`).
- **Setup Wizard:** `SecSetupWizard_Global`, `SetupWizard`, and `GoogleRestore` included.
- **SIM / Cellular:** Registers on LTE (`T-Mobile CZ`, `IN_SERVICE`, 4/4 bars).
- **Preinstalled KernelSU-Next Manager:** Included in `/system/app/KernelSUNextManager/` (`kwlkkw.odbaum.pebxnq`, `v3.2.0-spoofed`, exact match for kernel `KSU_VERSION=33130` / `v3.2.0` + `SUSFS v2.1.0`).
- **Native Settings-Integrated GitHub OTA Updater (Settings -> Software update):**
  - Integrated directly into Samsung's native **Settings -> Software update** row (`top_level_software_update` via `com.wssyncmldm` + `com.idm.fotaagent.enabler.ui.userinit.UserInitEntryActivity` alias, authentic icon & layout, native back chevron, no app drawer clutter, no `SecSettings.apk` re-signing).
  - Pure Android SDK (API 35) DayNight AMOLED UI styled to match One UI 9.
  - Checks `https://api.github.com/repos/LolFailKO352/oneui9-raphael/releases/latest`, supports split GitHub Release assets (`.zip.001`, `.zip.002`, ...), merges them, and verifies `SHA-256` **without root**.
  - Automatic flashing writes `/cache/recovery/openrecoveryscript` for OrangeFox recovery via KernelSU-Next `su` (grant root once in the preinstalled KernelSU-Next Manager; if root is not granted, the dialog shows the exact manual ZIP path and a button to open KernelSU-Next Manager).

## Key Fixes in Build #16 (`2026.12.27`)
- **Audio Policy & Mono Speaker Fix:** Installed `raphael`'s `audio_policy_configuration.xml` as `/system/etc/audio_policy_configuration_sec.xml`; disabled `DUAL_SPEAKER`, `spk_stereo`, `DOLBY_AUDIO`, `HEADTRACKING_EFFECT`, `MUSIC_ALBUMART_3DAUDIO`, and `ro.audio.spatializer_enabled` for `raphael`'s single bottom TFA98xx speaker.
- **`com.android.bt.apex`:** Patched `BluetoothManagerService.getSecBTAIDLServiceMockable()` (`waitForService` -> `checkService` for missing `ISehBluetooth/default`) and `initSecBluetoothService()`, removed stale BT OAT/VDEX files. `dumpsys bluetooth_manager` responds immediately (`rc=0`).
- **`libsec_wvkprov_serverHal.so`:** Patched blocking `AServiceManager_waitForService` for missing `ISehWidevineKeyProv/default`.
- **Removed Bloat / Crashing APKs:** Removed 23 unnecessary/crashing directories including `BluetoothAgent`, `BeaconManager`, and `NetworkDiagnostic`.
- **`telephony-common.jar`:** Patched `GsmCdmaPhone.isUiccApplicationsEnabled()` and `PhoneSwitcherForMultiSim.handleRilCommands()`.
- **`MiuiCamera`:** Moved from `/product/priv-app` to `/system/priv-app` with priv-app permissions XML and 7 Xiaomi `.so` libraries.
- **Built-in OTA Updater + KernelSU-Next Manager:** Added `OneUI9Updater.apk` (`com.wssyncmldm`) and matching `KernelSUNextManager.apk` (`v3.2.0-spoofed`, `kwlkkw.odbaum.pebxnq`) to `/system/app/`.

## Known Limitations
- **Display Refresh Rate — 60 Hz Hardware Limit:** The `EA8076` panel DTS sets `qcom,mdss-dsi-panel-framerate = <60>` (`supportedModes` reports only `60.000004 Hz`). 90 Hz and 120 Hz are not supported by this hardware.
- **Screen Lock / FRP:** If Factory Reset Protection (`FRP state: true` on `/dev/block/bootdevice/by-name/frp`) remains active from a previous ROM, Android blocks setting a new PIN/lock until the original Google account or previous PIN is verified in Setup Wizard.
- **Mobile Data:** LTE registers on `T-Mobile CZ` (`IN_SERVICE`, `dataAllowed=true`), but vendor `IRadio@1.4` `qcrild` currently returns `SETUP_DATA_CALL ERROR_UNSPECIFIED(0xffff)` for PDP contexts (`internet.t-mobile.cz` and `IMS`).
- **Bluetooth:** No longer deadlocks `system_server`, but without Samsung VaultKeeper (`bt_btif_storage: vkSupport = true`) initialization hits `BLE_START_TIMEOUT` (20 s).
- **OTA Auto-Install Root Requirement:** Downloading, merging, and SHA-256 verification work without root. Automatic `OpenRecoveryScript` writing requires granting root to **Software update** (`com.wssyncmldm`) in KernelSU-Next Manager (rootless writing to `/cache/recovery/` would require signing the APK with Samsung's private platform key).

## Installation (OrangeFox Recovery)
Because GitHub Releases caps individual assets at **2 GiB**, the flashable ZIP is split into `.zip.001`, `.zip.002`, ... (the built-in OTA updater handles downloading, merging, and SHA-256 verification automatically).

For manual flashing:
1. Download all `.zip.001`, `.zip.002`, ... parts and `SHA256SUMS.txt` from the latest Release.
2. Merge the parts and verify the checksum:
   - **Linux / macOS / Git Bash:**
     ```bash
     cat OneUI9-S948B-raphael-2026.12.27.zip.* > OneUI9-S948B-raphael-2026.12.27.zip
     sha256sum -c SHA256SUMS.txt
     ```
   - **Windows PowerShell:**
     ```powershell
     cmd /c copy /b OneUI9-S948B-raphael-2026.12.27.zip.* OneUI9-S948B-raphael-2026.12.27.zip
     Get-FileHash OneUI9-S948B-raphael-2026.12.27.zip -Algorithm SHA256
     ```
3. Boot into **OrangeFox recovery** (`raphael`) and ensure `/dev/block/mapper/{system,system_ext,product}` are sized appropriately.
4. Flash `OneUI9-S948B-raphael-2026.12.27.zip` (uses `zstd`, built into OrangeFox at `/sbin/zstd`).
5. On a **clean install from another ROM**, run **Format Data -> yes**, then reboot.

## Repository Structure
- `updater/` — Source code for the native Settings-integrated `OneUI9Updater.apk` (pure Android SDK API 35, no external dependencies)
- `scripts/` — Build, patch, repack, and flashable ZIP generation scripts
- **Releases** — Flashable ZIP packages (`YYYY.MM.DD`), `SHA256SUMS.txt`, and `update.json`
