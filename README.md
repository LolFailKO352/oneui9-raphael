# One UI 9.0 (SM-S948B / Android 17) for Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael`)

Port Samsung **One UI 9.0 (Android 17, SDK 37, Galaxy S26 Ultra `SM-S948B` EUX)** pro Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael`, SM8150) s vlastním kernelem **Linux 4.14.357 (KernelSU-Next + SuSFS + UVC webcam + NFLOG)**.

> ⚠️ **Poznámka:** Experimentální port stavěný nad původními `vendor`/`odm` oddíly (`raphael` retrofitted dynamic partitions: `ro.boot.super_partition=system`).

## Stav funkcí (Build #16 / `2026.12.27` — ověřeno na `raphael`)
- **Boot & stabilita:** Bootuje ~32 s, `system_server` stabilní (`Watchdog !@Sync: 2..8`, heap 66/153 MB, žádné ANR ani soft-rebooty)
- **Nastavení:** Všechny testované obrazovky (`SETTINGS`, `WIFI`, `BLUETOOTH`, `SECURITY`, `DEVICE_INFO`) se otevírají bez pádů a bez zamrzání
- **Displej:** `1080x2340 @ 420 dpi`
- **Audio:** `audioserver` + `android.hardware.audio.service` běží, `STREAM_MUSIC` směruje na `speaker` (`audio_effects_sec.xml`)
- **Fotoaparát & vysouvací kamerka:** Leica Camera (`com.android.camera`) se Samsung ikonou v `/system/priv-app/MiuiCamera` se spouští bez `UnsatisfiedLinkError`; `PopupCameraDaemon` běží
- **Optický FOD:** Zarovnaný na hardwarové souřadnice `Rect(445, 1931 - 634, 2120)` (`190×190`), `fod_lightd` běží, `HAL deaths: 0`
- **USB webkamera:** Kernel `4.14.357-KSUN-SuSFS-UVC-NFLOG` s UVC a `/dev/video*`
- **Setup Wizard:** `SecSetupWizard_Global`, `SetupWizard` a `GoogleRestore` přítomny
- **SIM / síť:** Registrace na `T-Mobile CZ` LTE `IN_SERVICE` (4/4 čárky)
- **OTA Updater (`Aktualizace softwaru` / `Software update`):**
  - Vestavěná aplikace ve stylu One UI 9 (`updater/`, čisté Android SDK API 35, dark/light DayNight)
  - Kontroluje nejnovější release na `LolFailKO352/oneui9-raphael` přes GitHub Releases API (`update.json` + `.zip` / `.zip.001..NNN` + `SHA256SUMS.txt`)
  - Stažené rozdělené části sama spojí, ověří `SHA-256` a přes KernelSU-Next `su` zapíše `/cache/recovery/openrecoveryscript` pro instalaci v OrangeFox recovery
  - Allowlistována v `/system/etc/sysconfig/allowed-system-preload-apps.xml` a přiložena v `/system/app/OneUI9Updater/OneUI9Updater.apk`

## Opravy v Build #16 (`2026.12.27`)
- **`com.android.bt.apex`:** Opraven deadlock v `BluetoothManagerService.getSecBTAIDLServiceMockable()` (`waitForService` → `checkService` pro chybějící `ISehBluetooth/default`) a `initSecBluetoothService()`, odstraněny staré BT OAT/VDEX soubory. `dumpsys bluetooth_manager` nyní odpovídá okamžitě (`rc=0`) a neblokuje `system_server`.
- **`libsec_wvkprov_serverHal.so`:** Odstraněno nekonečné čekání na chybějící `ISehWidevineKeyProv/default`.
- **Odstraněný bloat / padající balíky:** 23 nepotřebných adresářů včetně `BluetoothAgent`, `BeaconManager` a `NetworkDiagnostic`.
- **`telephony-common.jar`:** Patche `GsmCdmaPhone.isUiccApplicationsEnabled()` a `PhoneSwitcherForMultiSim.handleRilCommands()`.
- **`MiuiCamera`:** Přesun z `/product/priv-app` do `/system/priv-app` s permissions XML a 7 Xiaomi `.so` knihovnami.

## Známá omezení (férově)
- **Obnovovací frekvence displeje — max. 60 Hz:** Panel `EA8076` má v DTS hardwarový limit `qcom,mdss-dsi-panel-framerate = <60>` (`supportedModes` hlásí pouze `60.000004 Hz`). 90 Hz / 120 Hz není na tomto hardwaru podporováno.
- **Zámek obrazovky / FRP:** Při přechodu z předchozí ROM může zůstat aktivní Factory Reset Protection (`FRP state: true`, oddíl `/dev/block/bootdevice/by-name/frp`). Android v tom případě bezpečnostně blokuje nastavení nového PINu/zámku, dokud uživatel neprojde ověřením předchozího účtu/PINu v Setup Wizardu.
- **Mobilní data:** SIM se registruje do LTE (`T-Mobile CZ`, `IN_SERVICE`, `dataAllowed=true`), ale vendor `IRadio@1.4` `qcrild` aktuálně vrací `SETUP_DATA_CALL ERROR_UNSPECIFIED(0xffff)` pro datové PDP kontexty (`internet.t-mobile.cz` i `IMS`).
- **Bluetooth:** Nezpůsobuje již deadlock `system_server`, ale kvůli chybějícímu Samsung VaultKeeperu (`bt_btif_storage: vkSupport = true`) končí inicializace na `BLE_START_TIMEOUT` (20 s).
- **KernelSU-Next `su`:** Je potřeba explicitně povolit pro `Aktualizace softwaru` v KernelSU-Next Manageru, aby fungovala automatická instalace přes `OpenRecoveryScript`.

## Instalace (OrangeFox recovery)
1. Stáhněte všechny části z nejnovějšího Release (`OneUI9-S948B-raphael-2026.12.27.zip.001`, `.002`, …) a `SHA256SUMS.txt`.
2. Spojte části do jednoho ZIP archivu a ověřte hash:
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
3. Nabootujte do **OrangeFox recovery** (`raphael`) a ujistěte se, že `/dev/block/mapper/{system,system_ext,product}` mají dostatečnou velikost.
4. Naflashujte `OneUI9-S948B-raphael-2026.12.27.zip` (vyžaduje `zstd` v recovery — OrangeFox ho má vestavěný v `/sbin/zstd`).
5. Při **čisté instalaci z jiné ROM** proveďte v OrangeFox **Format Data → yes**, potom restartujte.

## Struktura repozitáře
- `updater/` — zdrojový kód aplikace `OneUI9Updater.apk` (čisté Android SDK API 35)
- `scripts/` — skripty pro patchování One UI 9 image, sestavení updateru a tvorbu flashovatelného ZIPu
- **Releases** — flashovatelné balíčky, `SHA256SUMS.txt` a `update.json` (tag podle data `YYYY.MM.DD`)
