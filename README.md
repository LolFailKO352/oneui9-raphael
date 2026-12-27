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
| **Latest Build** | **`2026.12.27.1`** (Build #17) — `4,378,307,670` B (`SHA-256: b0e083ea...a445`) |

---

## Feature Status

| Feature | Status | Notes |
| :--- | :---: | :--- |
| **Boot & Stability** | ✅ Working | Boots in ~26–32 s; verified **9h 25m+** uptime (load avg `0.64`), no watchdog reboots or ANRs |
| **One UI Settings & Setup Wizard** | ✅ Working | `SETTINGS`, `WIFI`, `BLUETOOTH`, `SECURITY`, `DEVICE_INFO` open cleanly; `SecSetupWizard_Global` + `GoogleRestore` included |
| **Wi-Fi** | ✅ Working | Verified live (including OTA checks and downloads) |
| **Bluetooth** | ✅ Working | `State: ON`, `0` crashes, `A2DP Source Enabled` (`SBC`/`aptX`/`SSC`), device scanning confirmed *(headset audio playback untested)* |
| **Media Audio & Speaker** | ✅ Working | Native `48000 Hz PCM_24_BIT_PACKED` (`Primary Output` + `Deep Buffer`, 0 underruns), mono TFA98xx tuning |
| **In-Call Audio & Microphone** | ✅ Working | Verified live in real calls via `VOICEMMODE1_VSID` routing and `Built-In Mic` / `Built-In Back Mic` |
| **Cellular (Voice / Signal)** | ✅ Working | LTE registers on `T-Mobile CZ` (`IN_SERVICE`, 4/4 bars); voice calls work |
| **OLED Color Calibration** | ✅ Working | `ColorMode::NATIVE (0)` + `saturation=1.18` persisting across reboots |
| **Wallpaper & Style (`DressRoom`)** | ✅ Working | Full 65 MB One UI 9 `DressRoom.apk`; `SepWallpaperProvider` stub fixes `Done` apply crash |
| **Live Infinity Wallpapers (S8 / Note 8 / S9 / Note 9)** | ✅ Working | **20** OpenGL ES 2.0 live themes integrated natively in **Wallpaper and style → Featured** with `Interactive` badges & official portrait thumbnails |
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
   cat OneUI9-S948B-raphael-2026.12.27.1.zip.* > OneUI9-S948B-raphael-2026.12.27.1.zip
   sha256sum -c SHA256SUMS.txt
   ```

   **Windows (PowerShell)**
   ```powershell
   cmd /c copy /b OneUI9-S948B-raphael-2026.12.27.1.zip.* OneUI9-S948B-raphael-2026.12.27.1.zip
   Get-FileHash OneUI9-S948B-raphael-2026.12.27.1.zip -Algorithm SHA256
   ```

3. Boot into **OrangeFox Recovery** (`raphael`) and flash `OneUI9-S948B-raphael-2026.12.27.1.zip` (uses built-in `/sbin/zstd`).
4. **Hybrid installer options:**
   - **Interactive (manual flash):** Use **Volume Up = YES / Volume Down = NO** (8 s timeout → default) to choose ROM partitions, kernel `4.14.357` + `dtbo`, and cache wipe. Selections are saved to `/sdcard/oneui9_options.conf`.
   - **Unattended (OTA / repeat flash):** Automatically skips prompts when launched via `/cache/recovery/openrecoveryscript` or when `/sdcard/oneui9_options.conf` already exists.
5. On a **clean install from another ROM**, run **Format Data → `yes`** before rebooting.

<details>
<summary><b>Checksums for <code>2026.12.27.1</code></b></summary>

```text
b0e083eaa0897e4493a08e700b996d93ae6855a6381e15b567fa6cb5a98da445  OneUI9-S948B-raphael-2026.12.27.1.zip
873fbaef2602318e93313bf8c9b9da9682c626b9b8550801126e92a35812d857  OneUI9-S948B-raphael-2026.12.27.1.zip.001
8b2556dc02eb86a789ec25434b309d8bf03c6948da999c060d622f26f62b04f3  OneUI9-S948B-raphael-2026.12.27.1.zip.002
c168ef07792bbebd8975a494d60664c1d5791b4bb1dfa1b256107bbd2b80560c  OneUI9-S948B-raphael-2026.12.27.1.zip.003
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
