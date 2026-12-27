# One UI 9.0 (`SM-S948B` / Android 17) for Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael`)

[![Sponsor LolFailKO352 on GitHub](https://img.shields.io/badge/Sponsor-GitHub%20Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/LolFailKO352)

Experimental port of **Samsung One UI 9.0 (Android 17, SDK 37, Galaxy S26 Ultra `SM-S948B` EUX)** for **Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael`, SM8150)**, running over untouched stock `vendor`/`odm` partitions with a custom **Linux 4.14.357 (KernelSU-Next v3.2.0 + SuSFS v2.1.0 + UVC webcam + NFLOG)** kernel.

> **Note:** `raphael` uses retrofitted dynamic partitions (`ro.boot.super_partition=system`).

## Feature Status (Build #16 / `2026.12.27`)
- **Boot & Stability:** Boots in ~26–32 s; verified **9h 25m+ continuous uptime** with load average `0.64`, zero Watchdog soft-reboots, and zero ANRs.
- **Settings:** Tested Settings sub-menus (`SETTINGS`, `WIFI`, `BLUETOOTH`, `SECURITY`, `DEVICE_INFO`) open cleanly without crashes or freezes.
- **Bluetooth (Fixed):** Patched `AServiceManager_getService@plt` (`0x6d40`) in `/system/lib64/libvkmanager.so` to return `NULL` immediately instead of blocking 5× 5 s waiting for missing Samsung `ISehVaultKeeper` (`BLE_START_TIMEOUT`). Verified live: **`State: ON`**, **`Bluetooth crashed 0 times`**, **`A2DP Source State: Enabled`** (`SBC`, `aptX`, `SSC`), and device scanning working.
- **Media Audio & Speaker Tuning (Fixed):** Restored `/system/etc/audio_policy_configuration_sec.xml` (One UI 9's `libaudiopolicycomponents.so` ignores plain `audio_policy_configuration.xml` and fell back to `44100 Hz PCM_16_BIT`). Verified live at native **`48000 Hz PCM_24_BIT_PACKED`** (`Primary Output`, `Deep Buffer`, zero underruns, `Earpiece`, `Speaker`, `BT A2DP`), `DUAL_SPEAKER=FALSE`, `MULTI_MIC=2`, `mDsEnable=0`, and `ro.audio.spatializer_enabled=false`.
- **In-Call Audio & Microphone (Fixed):** Verified live during real calls. Patched `AudioService.smali` inside `/system/framework/services.jar` to send Qualcomm **`vsid=297816064;call_state=2`** (`VOICEMMODE1_VSID = 0x11C05000`) before `AudioSystem.setPhoneState(MODE_IN_CALL)` and `call_state=1` on `MODE_NORMAL`, driving `raphael`'s `voicemmode1-call` mixer path and `VoiceMMode1` (`PCM 00-02`) directly (with `vendor.audio.feature.multi_voice_session.enable=true`). Added `Built-In Mic,Built-In Back Mic` to `primary input`.
- **Display & OLED Color Calibration (Fixed):** `1080x2340 @ 420 dpi`. Restored rich OLED colors via `init.raphael_color.rc` (`persist.sys.sf.color_mode=0`, `native_mode=2`, `color_saturation=1.18` on `early-boot`/`boot`/`boot_completed`) and `settings put system display_color_mode 2` -> verified live **`ColorMode::NATIVE (0)`** persisting across reboots.
- **Wallpaper and Style (`DressRoom`) + Classic S8+ Infinity Live Wallpapers:**
  - Restored `/system/priv-app/DressRoom/DressRoom.apk` (65 MB, stored native libs, `extractNativeLibs=false`).
  - Integrated `/product/app/S8InfinityWallpaper/S8InfinityWallpaper.apk` (`com.infinity.wallpaper`, allowlisted, **no app drawer icon**, test chart removed) directly into the native **Live wallpapers** picker (`Infinity Black`, `Blue`, `Gold`, `Orchid`, `Pink`, `Silver` — Samsung's real S8+ OpenGL ES 2.0 shaders & ASTC textures).
- **Camera & Pop-up Front Camera:** Leica Camera (`com.android.camera`) with the Samsung Camera icon lives in `/system/priv-app/MiuiCamera` with 7 Xiaomi `.so` libraries (`CAMERA_RUNNING=OK`); `PopupCameraDaemon` running (see Known Limitations regarding Hall calibration on worn/magnetized sensors).
- **Optical FOD:** Aligned to hardware coordinates `Rect(445, 1931 - 634, 2120)` (`190x190`), `fod_lightd` running, `HAL deaths: 0`.
- **USB Webcam Support:** Custom kernel `4.14.357-KSUN-SuSFS-UVC-NFLOG` with UVC webcam gadget support (`/dev/video*`).
- **Setup Wizard & Cellular:** `SecSetupWizard_Global`, `SetupWizard`, and `GoogleRestore` included. LTE registers on `T-Mobile CZ` (`IN_SERVICE`, 4/4 bars); voice calls & mic work.
- **Preinstalled KernelSU-Next Manager:** Included in `/system/app/KernelSUNextManager/` (`kwlkkw.odbaum.pebxnq`, `v3.2.0-spoofed`, extracted `lib/arm64/*.so`, exact match for kernel `KSU_VERSION=33130` / `v3.2.0` + `SUSFS v2.1.0`, cert SHA-256 `79e59011...`). Verified live: `Crowning manager: kwlkkw.odbaum.pebxnq`.
- **Native Settings-Integrated GitHub OTA Updater (Settings -> Software update):**
  - Integrated directly into Samsung's native **Settings -> Software update** row (`top_level_software_update` via `com.wssyncmldm` + `com.idm.fotaagent.enabler.ui.userinit.UserInitEntryActivity` alias, zero `SecSettings.apk` re-signing).
  - Pure Android SDK (API 35) DayNight AMOLED UI matching One UI 9.
  - Checks `https://api.github.com/repos/LolFailKO352/oneui9-raphael/releases/latest`, downloads & merges split `.zip.001..NNN` assets, and verifies `SHA-256` **without root**.
  - Automatic flashing writes `/cache/recovery/openrecoveryscript` for OrangeFox recovery via KernelSU-Next `su` (grant root once in the preinstalled KernelSU-Next Manager; otherwise displays the manual ZIP path + shortcut button).
- **Hybrid Interactive / Unattended Flashable ZIP:**
  - **Manual flash in OrangeFox:** Prompts with **Volume Keys** (`Vol+ = YES`, `Vol- = NO`, 8 s timeout -> defaults) for ROM partitions, Kernel `4.14.357` + `dtbo`, and cache wipe, saving choices to `/sdcard/oneui9_options.conf`.
  - **OTA / Unattended mode:** Automatically skips prompts when invoked via `/cache/recovery/openrecoveryscript` or when `/sdcard/oneui9_options.conf` is present.

## Known Limitations
- **Display Refresh Rate — 60 Hz Hardware Limit:** The `EA8076` panel DTS sets `qcom,mdss-dsi-panel-framerate = <60>` (`supportedModes` reports only `60.000004 Hz`). 90 Hz and 120 Hz are not supported by this hardware.
- **Screen Lock / FRP:** If Factory Reset Protection (`FRP state: true` on `/dev/block/bootdevice/by-name/frp`) remains active from a previous ROM, Android blocks setting a new PIN/lock until verified in Setup Wizard.
- **Mobile Data:** LTE registers on `T-Mobile CZ` (`IN_SERVICE`), but vendor `IRadio@1.4` `qcrild` returns `SETUP_DATA_CALL ERROR_UNSPECIFIED(0xffff)` for PDP contexts (`internet.t-mobile.cz` and `IMS`).
- **Note 8 / S9 / Note 9 Live Infinity Wallpapers:** All 6 authentic **Galaxy S8+** OpenGL Infinity live wallpapers are bundled natively. Separate SystemUI live Infinity engines for Note 8, S9, and Note 9 are not bundled yet because Samsung baked them into `SystemUI.apk` inside multi-GB Odin firmwares rather than standalone APKs.
- **Bluetooth Audio Playback:** Adapter enables cleanly with zero crashes and discovers devices; physical headset pairing/playback has not yet been tested end-to-end.
- **Pop-up Camera Hall Calibration:** Missing `/mnt/vendor/persist/sensors/hall_calidata.txt` + magnetic readings outside factory `y-axis[-1800, 3000]` cause `MI_DAEMON` to retract the motor (`notice = 12` / `18`). Keep away from magnets when calibrating.
- **OTA Auto-Install Root Requirement:** Download/merge/SHA-256 verification require zero root; automatic `OpenRecoveryScript` creation needs root granted to `com.wssyncmldm` in KernelSU-Next Manager.

## Installation (OrangeFox Recovery)
Because GitHub Releases caps individual assets at **2 GiB**, the flashable ZIP is split into `.zip.001`, `.zip.002`, ... (handled automatically by the built-in OTA updater).

For manual flashing:
1. Download all `.zip.001`, `.zip.002`, ... parts and `SHA256SUMS.txt` from the latest Release.
2. Merge the parts and verify SHA-256:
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
3. Boot into **OrangeFox recovery** (`raphael`) and flash `OneUI9-S948B-raphael-2026.12.27.zip` (uses built-in `/sbin/zstd`). Choose options with **Volume Up / Volume Down** (or wait 8 s per prompt for defaults).
4. On a **clean install from another ROM**, run **Format Data -> yes**, then reboot.

## Repository Structure
- `updater/` — Source code for the native Settings-integrated `OneUI9Updater.apk` (pure Android SDK API 35)
- `scripts/` — Build, patch, repack, and hybrid flashable ZIP generation scripts
- **Releases** — Flashable ZIP packages (`YYYY.MM.DD`), `SHA256SUMS.txt`, and `update.json`

## Support & Sponsor

If you find this port useful and would like to support ongoing development, consider sponsoring on [GitHub Sponsors](https://github.com/sponsors/LolFailKO352).

[![Sponsor LolFailKO352 on GitHub](https://img.shields.io/badge/Sponsor-GitHub%20Sponsors-ea4aaa?style=for-the-badge&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/LolFailKO352)
