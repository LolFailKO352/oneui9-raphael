<div align="center">

# One UI 9.0 for Redmi K20 Pro / Mi 9T Pro (`raphael`)

**Samsung One UI 9.0 (`SM-S948B` / Android 17, SDK 37) experimental port over untouched stock `vendor`/`odm`**

[![Release](https://img.shields.io/github/v/release/LolFailKO352/oneui9-raphael?label=Release&color=1f6feb)](https://github.com/LolFailKO352/oneui9-raphael/releases/latest)
[![Android](https://img.shields.io/badge/Android-17%20(SDK%2037)-3DDC84?logo=android&logoColor=white)](https://github.com/LolFailKO352/oneui9-raphael)
[![One UI](https://img.shields.io/badge/One%20UI-9.0%20(SM--S948B)-1428A0)](https://github.com/LolFailKO352/oneui9-raphael)
[![Kernel](https://img.shields.io/badge/Kernel-4.14.357%20KSUN%20%2B%20SuSFS-orange)](https://github.com/LolFailKO352/oneui9-raphael)
[![Sponsor LolFailKO352 on GitHub](https://img.shields.io/badge/Sponsor-GitHub%20Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/LolFailKO352)

[Overview](#overview) · [Status](#feature-status) · [Install](#installation) · [OTA Updater](#built-in-ota-updater) · [Technical Notes](#technical-notes) · [Limitations](#known-limitations) · [Sponsor](#support--sponsor)

</div>

---

## Overview

| Component | Details |
| :--- | :--- |
| **Target Device** | Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael`, Snapdragon 855 / SM8150) |
| **Partition Layout** | Retrofitted dynamic partitions (`ro.boot.super_partition=system`) |
| **Base Firmware** | Samsung Galaxy S26 Ultra (`SM-S948B` EUX), One UI 9.0 (`ro.build.version.oneui=90000`), Android 17 (SDK 37) |
| **Vendor / ODM** | Untouched stock `vendor` and `odm` partitions |
| **Kernel** | `4.14.357-KSUN-SuSFS-UVC-NFLOG` — UVC webcam gadget (`/dev/video*`) + NFLOG |
| **Root / Stealth** | KernelSU-Next `v3.2.0` (`KSU_VERSION=33130`) + SuSFS `v2.1.0` + matching spoofed Manager preinstalled |
| **Display** | `1080×2340 @ 420 dpi`, `ColorMode::NATIVE (0)`, **60 Hz** hardware limit (`EA8076`) |
| **Latest Build** | **`2026.12.27.2`** (Build #18) — `4,378,305,095` B (`SHA-256: d0347926...bfd9`) |

---

## Feature Status

| Feature | Status | Notes |
| :--- | :---: | :--- |
| **Boot & Stability** | ✅ Working | Boots in ~26–32 s; verified **9h 25m+** uptime (load avg `0.64`), no watchdog reboots or ANRs |
| **One UI Settings & Setup Wizard** | ✅ Working | `SETTINGS`, `WIFI`, `BLUETOOTH`, `SECURITY`, `DEVICE_INFO` open cleanly; `SecSetupWizard_Global` + `GoogleRestore` included |
| **Wi-Fi** | ✅ Working | Verified live (including OTA checks and downloads) |
| **Bluetooth** | ✅ Working | `State: ON`, `0` crashes, `A2DP Source Enabled` (`SBC`/`aptX`/`SSC`), device scanning confirmed *(headset audio playback untested)* |
| **Media Audio & Speaker** | ⚠️ Fix in `2026.12.27.2` | Switched `primary output` & `deep_buffer` to `PCM_16_BIT` (fixes `SoundAliveCore` rejecting `PCM_24_BIT_PACKED` / YouTube Music static & volume; verify on-device) |
| **Settings PIN Prompt (`ConfirmLockPassword`)** | ⚠️ Fix in `2026.12.27.2` | Patched `lib.engmode.samsung.so` (`ISehEngmode/default`) to eliminate 5,003 ms main-thread freeze (verify on-device) |
| **In-Call Audio & Microphone** | ✅ Working | Verified live in real calls via `VOICEMMODE1_VSID` routing and `Built-In Mic` / `Built-In Back Mic` |
| **Cellular (Voice / Signal)** | ✅ Working | LTE registers on `T-Mobile CZ` (`IN_SERVICE`, 4/4 bars); voice calls work |
| **OLED Color Calibration** | ✅ Working | `ColorMode::NATIVE (0)` + `saturation=1.18` persisting across reboots |
| **Wallpaper & Style (`DressRoom`)** | ✅ Working | Full 65 MB One UI 9 `DressRoom.apk`; `SepWallpaperProvider` stub fixes `Done` apply crash |
| **Live Infinity Wallpapers (S8 / Note 8 / S9 / Note 9)** | ✅ Working | **20** OpenGL ES 2.0 live themes in **Wallpaper and style → Featured**; `2026.12.27.2` adds `CommandDriver` (`samsung.android.wallpaper.*`) + `TYPE_GYROSCOPE` fallback (Note 9 Lock/AOD/Sleep + gyro verified live) |
| **Mobile Data (LTE / IMS)** | ✅ Working | Fixed `IRadio@1.4` `profileId` encoding (`T-Mobile CZ`, `rmnet_data2`, `ping 1.1.1.1` 0% loss, IMS IPv6 `VALID`) |
| **Camera (Rear / Leica)** | ✅ Working | Leica Camera (`com.android.camera`) with Samsung Camera icon + Xiaomi libs (`CAMERA_RUNNING=OK`) |
| **Optical FOD** | ✅ Working | Aligned to `Rect(445, 1931 - 634, 2120)` (`190×190`), `fod_lightd` running, `HAL deaths: 0` |
| **USB Webcam (UVC)** | ✅ Working | Kernel gadget support (`/dev/video*`) included in `4.14.357-KSUN-SuSFS-UVC-NFLOG` |
| **KernelSU-Next Manager** | ✅ Working | Auto-reinstalled into `/data/app/` on boot after factory reset (`v3.2.0-spoofed`, `KSU_VERSION=33130`) |
| **Settings-Integrated OTA Updater** | ✅ Working | Native **Settings → Software update** (`com.wssyncmldm`), clean release notes, rootless download + SHA-256 verification |
| **Pop-up Front Camera** | ⚠️ Partial | 600 ms debounce + `IMotorCallback` added; missing per-unit `hall_calidata.txt` still retracts motor (`notice = 14`) |
| **Screen Lock (PIN / Pattern)** | ⚠️ FRP-gated | Blocked on devices with active Factory Reset Protection (`FRP state: true`) until cleared via Setup Wizard |
| **90 / 120 Hz Refresh Rate** | ❌ Hardware limit | `EA8076` panel DTS reports only `60.000004 Hz` |

---

## Installation

> [!IMPORTANT]
> GitHub Releases enforces a **2 GiB** per-file limit, so the flashable ZIP is split into `.zip.001`, `.zip.002`, `.zip.003`. The built-in OTA updater merges them automatically.

### Manual Flash (OrangeFox Recovery)

1. Download **all split parts** (`.zip.001`, `.zip.002`, `.zip.003`) and `SHA256SUMS.txt` from the [latest Release](https://github.com/LolFailKO352/oneui9-raphael/releases/latest).
2. Merge the parts and verify the checksum:

   **Linux / macOS / Git Bash**
   ```bash
   cat OneUI9-S948B-raphael-2026.12.27.2.zip.* > OneUI9-S948B-raphael-2026.12.27.2.zip
   sha256sum -c SHA256SUMS.txt
   ```

   **Windows (PowerShell)**
   ```powershell
   cmd /c copy /b OneUI9-S948B-raphael-2026.12.27.2.zip.* OneUI9-S948B-raphael-2026.12.27.2.zip
   Get-FileHash OneUI9-S948B-raphael-2026.12.27.2.zip -Algorithm SHA256
   ```

3. Boot into **OrangeFox Recovery** (`raphael`) and flash `OneUI9-S948B-raphael-2026.12.27.2.zip` (uses built-in `/sbin/zstd`).
4. **Hybrid installer options:**
   - **Interactive (manual flash):** Use **Volume Up = YES / Volume Down = NO** (8 s timeout → default) to choose ROM partitions, kernel `4.14.357` + `dtbo`, and cache wipe. Selections are saved to `/sdcard/oneui9_options.conf`.
   - **Unattended (OTA / repeat flash):** Automatically skips prompts when launched via `/cache/recovery/openrecoveryscript` or when `/sdcard/oneui9_options.conf` already exists.
5. On a **clean install from another ROM**, run **Format Data → `yes`** before rebooting.

<details>
<summary><b>Checksums for <code>2026.12.27.2</code></b></summary>

```text
d03479261579fc22cb4df81b8621cba777aa82b82cd35083621cd957e8c5bfd9  OneUI9-S948B-raphael-2026.12.27.2.zip
84e4af1ed12a72ce541c9cfe7534bb063863b1f5b41005244d85ba2c6b7c1d00  OneUI9-S948B-raphael-2026.12.27.2.zip.001
0241c0af3712bec7c9a516053115b953421ff0e850b2c37bef7e08fd6e8af6a3  OneUI9-S948B-raphael-2026.12.27.2.zip.002
92c14fe5ac5de35ae226b4a358a124220c15b0f42911efb085d6ad567823d0fd  OneUI9-S948B-raphael-2026.12.27.2.zip.003
```

</details>

---

## Built-in OTA Updater

The port ships a lightweight **One UI 9-styled updater** (`OneUI9Updater.apk`, pure Android SDK API 35, DayNight AMOLED) hooked directly into **Settings → Software update** (`top_level_software_update` via `com.wssyncmldm` + `UserInitEntryActivity` alias — no `SecSettings.apk` re-signing).

- **No root required** to check `releases/latest`, download all split `.zip.*` parts, merge them, and verify `SHA-256`.
- **Automatic flashing** writes `/cache/recovery/openrecoveryscript` for OrangeFox via KernelSU-Next `su` (grant root once to `com.wssyncmldm` in the preinstalled KernelSU-Next Manager; without root, it shows the merged ZIP path for manual flashing).

---

## Technical Notes

<details>
<summary><b>Summary of Build #18 (<code>2026.12.27.2</code>) fixes</b></summary>

- **Infinity Wallpapers (`Note 9`, `S9`, `Note 8`):** Ported `CommandDriver` + `Compat` + `AodKeepAlive` from S8, extended to handle One UI 9's `samsung.android.wallpaper.*` prefix (`goingtosleep`, `wakingup`, `keyguardgoingaway`) and `mGLSurfaceView` field fallback. Added `TYPE_GYROSCOPE` (`4`) fallback for nonexistent Samsung private gyro `0x1002b`, fixed `AlarmManager.setExact`/`Context.registerReceiver` to use `invoke-static` `Compat` helpers, removed unused `DebugCmdReceiver`, and removed the duplicate `SepWallpaperProvider` stub from Note 9. Verified live on `Note 9 Infinity Blue` (`SLEEP_LOCK` → `mode 0`, `AOD_START` → `mode 1`, `WAKE_LOCK` → `mode 2`, `registerGyro 20000us latency 0 -> true`).
- **Media audio static & volume (`audio_policy_configuration_sec.xml`):** Live `AudioOut_1D` (`deep_buffer`) logged 267 FIFO underruns and flat `-7.4 dB` output across volume steps `1–8` on `AUDIO_FORMAT_PCM_24_BIT_PACKED` (`0x6`), and disassembly of `libaudiosaplus_sec_legacy.so::isFormatSupported()` (`bitmask 0x3a`, `cmp w0, #6`) confirmed `0x6` is explicitly rejected. Switched `primary output` and `deep_buffer` to `AUDIO_FORMAT_PCM_16_BIT` (`0x1`), matching `vendor/etc/audio_io_policy.conf` and `Speaker` `devicePort`.
- **5-second Settings PIN prompt freeze (`lib.engmode.samsung.so`):** Live `ConfirmLockPassword` logcat showed a 5,003 ms main-thread block waiting for missing `vendor.samsung.hardware.security.engmode.ISehEngmode/default`. Patched `AServiceManager_getService@plt` (`0x11a40`, 16 bytes) to `mov x0, xzr; ret; nop; nop`.
- **OTA Updater bump:** Bumped `ro.oneui9.build.date=2026.12.27.2` and `OneUI9Updater.apk` (`2026.12.27.2` / `versionCode=202612272`).

</details>

<details>
<summary><b>Summary of Build #17 (<code>2026.12.27.1</code>) additions</b></summary>

- **Mobile Data (`IRadio@1.4`):** `RILUtils.IsApAssistSupported()` unconditionally returned `true` on Android 17, making Samsung's `convertToHalDataProfileWithCid14` send `(cid << 11) | profileId` (`2048`/`4098`), which stock Qualcomm `qcrild` rejected with `ERROR_UNSPECIFIED(0xffff)`. Switched `setDataProfile_1_4` and `setupDataCall_1_4` in `telephony-common.jar` to `convertToHalDataProfile14` and returned raw `profileId` from `makeProfileId`.
- **20 Live Infinity Wallpapers in `DressRoom`:** Extracted official Galaxy Note 8 (`SM-N950F`), Galaxy S9 (`SM-G960F`), and Galaxy Note 9 (`SM-N960F`) Infinity engines alongside S8 (`SM-G950F`), patched `PendingIntent.FLAG_IMMUTABLE`, Note 8's own `glanimationutil`, S9's 8 `#return-void-no-barrier` stubs, and redirected S9/Note 9 `ElementData.loadBitmap` calls through `AstcTexture.load()` (`glCompressedTexImage2D`). Integrated all 20 themes into `wallpaper-res.apk` via `resources_info_feature.json` (v`0.0.10`) with 20 portrait H.264 400×864 MP4 thumbnails (127 KB total, `ZIP_STORED`) for `ThumbnailFoldingLoader`. Added a `SepWallpaperProvider` stub (`null` return) in `S9InfinityWallpaper.apk` so `DressRoom` (`android.uid.system`) finishes **Done** without crashing on missing `com.samsung.android.wallpaper.live.provider.sepwallpaper`.
- **KernelSU-Next after factory reset:** Kernel `throne_tracker` only scans `/data/app/`. Added `init.raphael_ksun.rc` + `/system/bin/install_ksun_manager.sh` to run `pm install -r` from `/system/app/KernelSUNextManager/` once on boot if missing from `/data/app/`.
- **Pop-up camera debounce:** Added a 600 ms takeback debounce (cancelled on reopen) and `IMotorCallback` logging to `system_ext/framework/popupcamera.jar` while preserving `xiaomi.sensor.free_fall` drop protection.
- **OTA Updater (`2026.12.27.1`):** Stripped raw Markdown (`**`, `` ` ``, headings, list dashes) in the "What's new" view.

</details>

<details>
<summary><b>Summary of key Build #16 fixes</b></summary>

- **Bluetooth (`BLE_START_TIMEOUT`):** `libvkmanager.so` blocked 5× 5 s waiting for missing Samsung `ISehVaultKeeper/default`, exceeding the 20 s start timeout. Patched `AServiceManager_getService@plt` (`0x6d40`, 16 bytes) to return `NULL` immediately (`mov x0, xzr; ret; nop; nop`).
- **In-call audio & mic (`VoiceMMode1`):** `raphael`'s `mixer_paths_tavil.xml` only defines `voicemmode1-call` (`USECASE_VOICEMMODE1_CALL`, `PCM 00-02`), not `voice-call`. Kept `vendor.audio.feature.multi_voice_session.enable=true`, patched `AudioService.smali` in `services.jar` to send `vsid=297816064;call_state=2` (`MODE_IN_CALL`) and `call_state=1` (`MODE_NORMAL`), added `Built-In Mic,Built-In Back Mic` to `primary input`, and set `SEC_FLOATING_FEATURE_AUDIO_CONFIG_MULTI_MIC=2`.
- **Media audio:** Restored `raphael`'s policy as `/system/etc/audio_policy_configuration_sec.xml` (One UI 9 ignores plain `audio_policy_configuration.xml`). Applied mono speaker tuning (`DUAL_SPEAKER=FALSE`, `mDsEnable=0`, `ro.audio.spatializer_enabled=false`).
- **OLED colors:** Moved `persist.sys.sf.color_mode=0`, `native_mode=2`, and `color_saturation=1.18` out of `post-fs-data` (which `load_persist_props` overwrote) into `early-boot`, `boot`, and `sys.boot_completed=1` inside `init.raphael_color.rc`.
- **Stability:** Patched `com.android.bt.apex` + `libsec_wvkprov_serverHal.so` and debloated 23 crashing/unneeded system directories.
- **S8+ Live Infinity Wallpapers:** Placed cleaned `S8InfinityWallpaper.apk` (`CalibrationWallpaper` test chart removed) in `/product/app/S8InfinityWallpaper/` and allowlisted `com.infinity.wallpaper` in `/system/etc/sysconfig/allowed-system-preload-apps.xml`.
- **KernelSU-Next Manager:** Extracted `lib/arm64/*.so` for `/system/app/KernelSUNextManager/` (`v3.2.0-spoofed`, cert SHA-256 `79e59011...`) to match kernel `KSU_VERSION=33130`.

</details>

---

## Known Limitations

- **60 Hz hardware limit:** Panel DTS (`EA8076`) is locked to 60 Hz (`supportedModes` reports only `60.000004 Hz`).
- **Screen lock & FRP:** Active FRP on `/dev/block/bootdevice/by-name/frp` blocks configuring a new PIN/lock until cleared normally via Setup Wizard.
- **Pop-up camera Hall calibration:** Missing `/mnt/vendor/persist/sensors/hall_calidata.txt` and magnetic readings outside factory `y-axis[-1800, 3000]` cause `MI_DAEMON` to retract the motor (`notice = 14`). Calibration is per-device and intentionally not hardcoded in public releases.
- **Bluetooth headset audio:** Adapter enables cleanly and scans devices; physical A2DP/HFP headset playback has not been tested end-to-end yet.

---

## Repository Structure

```text
├── updater/    # Source code for OneUI9Updater.apk (pure Android SDK API 35, Settings-integrated)
├── scripts/    # ROM porting, binary patching, repack, and hybrid ZIP build scripts
└── README.md   # Documentation (flashable ROM packages are attached to GitHub Releases)
```

---

## Disclaimer & Credits

> [!WARNING]
> Experimental custom ROM provided **as-is**, without warranty. Always keep an `EFS` / `persist` / `vendor` / `boot` backup before flashing. This project is not affiliated with Samsung Electronics or Xiaomi.

- **S8+ Live Infinity Wallpaper engine:** [`tikkamasalla/samsung-galaxy-s8-live-wallpaper-port`](https://github.com/tikkamasalla/samsung-galaxy-s8-live-wallpaper-port) (bundled without the panel calibration test chart)
- **Root & Stealth:** KernelSU-Next & SuSFS
- **Recovery & Kernel Packaging:** OrangeFox Recovery & AnyKernel3

---

## Support & Sponsor

If you find this port useful and would like to support ongoing development, consider sponsoring on [GitHub Sponsors](https://github.com/sponsors/LolFailKO352).

[![Sponsor LolFailKO352 on GitHub](https://img.shields.io/badge/Sponsor-GitHub%20Sponsors-ea4aaa?style=for-the-badge&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/LolFailKO352)
