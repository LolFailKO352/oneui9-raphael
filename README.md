# One UI 9.0 (`SM-S948B` / Android 17) for Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael`)

Experimental port of **Samsung One UI 9.0 (Android 17, SDK 37, Galaxy S26 Ultra `SM-S948B` EUX)** for **Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael`, SM8150)**, running on top of untouched stock `vendor`/`odm` partitions with a custom **Linux 4.14.357 (KernelSU-Next + SuSFS + UVC webcam + NFLOG)** kernel.

> **Note:** `raphael` uses retrofitted dynamic partitions (`ro.boot.super_partition=system`). This port is experimental and actively iterated.

## Feature Status (Build #16 / `2026.12.27` — verified on `raphael`)
- **Boot & Stability:** Boots in ~32 s; `system_server` stays healthy (`Watchdog !@Sync: 2..8`, heap 66/153 MB, zero ANRs or Watchdog soft-reboots).
- **Settings:** Tested Settings sub-menus (`SETTINGS`, `WIFI`, `BLUETOOTH`, `SECURITY`, `DEVICE_INFO`) open cleanly with no crashes or freezes.
- **Display:** `1080x2340 @ 420 dpi`.
- **Camera & Pop-up Front Camera:** Leica Camera (`com.android.camera`) with the Samsung Camera icon lives in `/system/priv-app/MiuiCamera` with 7 Xiaomi `.so` libraries and launches cleanly (`CAMERA_RUNNING=OK`); `PopupCameraDaemon` runs.
- **Optical FOD:** Aligned to hardware coordinates `Rect(445, 1931 - 634, 2120)` (`190x190`), `fod_lightd` running, `HAL deaths: 0`.
- **Audio:** Basic speaker output works via `audioserver` / `audio_effects_sec.xml` (see Known Limitations — audio tuning/routing quirks are currently being investigated).
- **USB Webcam Support:** Custom kernel `4.14.357-KSUN-SuSFS-UVC-NFLOG` with UVC webcam gadget support (`/dev/video*`).
- **Setup Wizard:** `SecSetupWizard_Global`, `SetupWizard`, and `GoogleRestore` included.
- **SIM / Cellular:** Registers on LTE (`T-Mobile CZ`, `IN_SERVICE`, 4/4 bars).
- **Built-in One UI 9 GitHub OTA Updater (Settings -> Software update):**
  - Integrated directly into the native Samsung **Settings -> Software update** entry (`top_level_software_update` / `com.wssyncmldm` + `com.idm.fotaagent.enabler.ui.userinit.UserInitEntryActivity` alias, no launcher drawer clutter, no `SecSettings.apk` re-signing required).
  - Pure Android SDK (API 35) DayNight AMOLED UI styled to match One UI 9 Settings, with a native back button.
  - Checks `https://api.github.com/repos/LolFailKO352/oneui9-raphael/releases/latest`, supports split GitHub Release assets (`.zip.001`, `.zip.002`, ...), merges them, verifies `SHA-256`, and writes `/cache/recovery/openrecoveryscript` for automatic installation via OrangeFox recovery (requires KernelSU-Next root).

## Changes in Build #16 (`2026.12.27`)
- **`com.android.bt.apex`:** Patched `BluetoothManagerService.getSecBTAIDLServiceMockable()` (`waitForService` -> `checkService` for missing `ISehBluetooth/default`) and `initSecBluetoothService()`, removed stale BT OAT/VDEX files. `dumpsys bluetooth_manager` now responds immediately (`rc=0`) instead of deadlocking `system_server`.
- **`libsec_wvkprov_serverHal.so`:** Patched blocking `AServiceManager_waitForService` call for missing `ISehWidevineKeyProv/default`.
- **Removed Bloat / Crashing APKs:** Removed 23 unnecessary/crashing directories including `BluetoothAgent`, `BeaconManager`, and `NetworkDiagnostic`.
- **`telephony-common.jar`:** Patched `GsmCdmaPhone.isUiccApplicationsEnabled()` and `PhoneSwitcherForMultiSim.handleRilCommands()`.
- **`MiuiCamera`:** Moved from `/product/priv-app` to `/system/priv-app` with priv-app permissions XML and 7 Xiaomi `.so` libraries.
- **Native Settings OTA Integration:** Built `OneUI9Updater.apk` under package `com.wssyncmldm` so Samsung's native **Settings -> Software update** row launches our GitHub OTA Updater directly.

## Known Limitations
- **Display Refresh Rate — 60 Hz Hardware Limit:** The `EA8076` panel DTS specifies `qcom,mdss-dsi-panel-framerate = <60>` (`supportedModes` reports only `60.000004 Hz`). 90 Hz and 120 Hz are not supported on this hardware.
- **Screen Lock / FRP:** If Factory Reset Protection (`FRP state: true` on `/dev/block/bootdevice/by-name/frp`) remains active from a previous ROM, Android blocks setting a new PIN/lock until the original Google account or previous PIN is verified in Setup Wizard.
- **Mobile Data:** The SIM registers on LTE (`T-Mobile CZ`, `IN_SERVICE`, `dataAllowed=true`), but vendor `IRadio@1.4` `qcrild` currently returns `SETUP_DATA_CALL ERROR_UNSPECIFIED(0xffff)` for PDP contexts (`internet.t-mobile.cz` and `IMS`).
- **Bluetooth:** No longer deadlocks `system_server`, but without Samsung VaultKeeper (`bt_btif_storage: vkSupport = true`) initialization hits `BLE_START_TIMEOUT` (20 s).
- **Audio Quirks:** Speaker audio works, but audio routing/effects are currently being diagnosed and tuned.
- **KernelSU-Next Root:** Root must be explicitly granted to **Software update** (`com.wssyncmldm`) in KernelSU-Next Manager for automatic `OpenRecoveryScript` flashing.

## Installation (OrangeFox Recovery)
Because GitHub Releases limits individual assets to **2 GiB**, the flashable ZIP is split into `.zip.001`, `.zip.002`, ... (the built-in OTA updater downloads, merges, and verifies them automatically).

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
3. Boot into **OrangeFox recovery** (`raphael`) and confirm `/dev/block/mapper/{system,system_ext,product}` have sufficient size.
4. Flash `OneUI9-S948B-raphael-2026.12.27.zip` (uses `zstd`, built into OrangeFox at `/sbin/zstd`).
5. On a **clean install from another ROM**, run **Format Data -> yes**, then reboot.

## Repository Structure
- `updater/` — Source code for the native Settings-integrated `OneUI9Updater.apk` (pure Android SDK API 35, no external dependencies)
- `scripts/` — Build, patch, repack, and ZIP generation scripts
- **Releases** — Flashable ZIP packages (date-versioned `YYYY.MM.DD`), `SHA256SUMS.txt`, and `update.json`
