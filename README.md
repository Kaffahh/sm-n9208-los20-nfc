# SM-N9208 Note 5 - Stock Recovery, Debloat & LineageOS 20 NFC (PN547/PN548AD) Research

Dokumentasi dan eksperimen untuk menghidupkan kembali **Samsung Galaxy Note 5 (SM-N9208, Exynos 7420)** - termasuk perbaikan **NFC (`PN548AD` / `/dev/pn547`)**, **S-Pen**, debloat tanpa root, dan riset port **NXP PN547/PN548AD NFC ke LineageOS 20 (Android 13)**.

> *English summary: Research, scripts, and configs for Samsung Galaxy Note 5 **SM-N9208** (Southeast Asia / Dual-SIM). Documents why unified `noblelte` LineageOS 20 builds fail NFC on SM-N9208, safe Stock Android 7.0 (`N9208XXU5CVG1`) recovery via Heimdall + ADB debloat, and ongoing work to bring up NXP **PN548AD (`/dev/pn547`)** NFC on LineageOS 20.*

---

## Key Hardware Discovery

Unified `noblelte` AOSP/LineageOS builds target the SM-N920C (`S3FWRN5` / `sec-nfc`), which fails on SM-N9208:

| Environment | NFC Stack | Result |
| :--- | :--- | :--- |
| **LineageOS 20 (`noblelte`)** | `android.hardware.nfc@1.2-service.exynos7420` → `sec-nfc` (`5-0027`) | `exynos5-hsi2c 13670000.hsi2c: ack was not received at write` / `sec-nfc 5-0027: send failed: return: -6` |
| **Stock SM-N9208 (`NRD90M.N9208XXU5CVG1`)** | **NXP PN548AD** (`/dev/pn547`, `libnfc-nxp.conf`, `libnfc-nxp_RF.conf`, `libpn548ad_fw.so`) | **Working ✅** |

Reference firmware blob (pull from your own SM-N9208 Stock ROM - not committed here):
- `/system/vendor/firmware/libpn548ad_fw.so` - `38031` bytes, MD5 `5c269aadfc82ad987d6a27775a282358`

---

## What's In This Repo

| Path | Description |
| :--- | :--- |
| [`CHECKLIST_SM-N9208.md`](./CHECKLIST_SM-N9208.md) | Panduan clean flash Stock Android 7.0 (`N9208XXU5CVG1`, XID, binary `U5`), verifikasi hardware, & optimasi baterai/baca manhwa. |
| [`debloat_n9208.sh`](./debloat_n9208.sh) | Script ADB debloat tanpa root (`pm uninstall -k --user 0`) - menghapus 36+ bloatware sambil mempertahankan NFC, Samsung Health/HRM, Play Services, WebView, S-Pen, Dual-SIM, & Galaxy Store. |
| [`nfc_backup_n9208/etc/`](./nfc_backup_n9208/etc/) | Konfigurasi NFC NXP asli yang diekstrak dari Stock SM-N9208 (`libnfc-nxp.conf`, `libnfc-nxp_RF.conf`, `libnfc-brcm.conf`, `nfcee_access.xml`, `security_nfc_profile.dat`). |
| [`patches/0001-kernel-noblelte-uni-pn547.patch`](./patches/0001-kernel-noblelte-uni-pn547.patch) | Patch kernel `lineage-20` untuk mengaktifkan `CONFIG_NFC_PN547=y` + node DTS `pn547@2B` di `exynos7420-noblelte_uni_open_09.dts` (pengganti `sec-nfc@27`) + fix assembler `proc.S` untuk GCC modern. |

---

## Quick Fixes Documented

- **S-Pen tidak terdeteksi di Stock 7.0** (padahal hardware `sec_e-pen` & Air Command normal):
  ```bash
  adb shell settings put system pen_detect_mode_disabled 0
  ```
- **Skala animasi `0.5x`** untuk UI lebih responsif:
  ```bash
  adb shell settings put global window_animation_scale 0.5
  adb shell settings put global transition_animation_scale 0.5
  adb shell settings put global animator_duration_scale 0.5
  ```
- **Restore paket hasil debloat:**
  ```bash
  adb shell cmd package install-existing <package.name>
  ```

---

## Roadmap: LineageOS 20 + PN548AD NFC on SM-N9208

Referensi utama yang sudah terbukti jalan di Exynos 7420 lain (`SM-G9209` / `zerofltectc` dengan chip `PN548AD` & firmware `libpn548ad_fw.so` yang sama):
- [yaxiaiyuting/zerofltectc-los20-fix](https://github.com/yaxiaiyuting/zerofltectc-los20-fix)
- [samsungexynos7420/android_kernel_samsung_universal7420](https://github.com/samsungexynos7420/android_kernel_samsung_universal7420)

Planned steps:
- [x] Verify exact SM-N9208 NFC hardware (`/dev/pn547`, `libpn548ad_fw.so`)
- [x] Recover & verify Stock `NRD90M.N9208XXU5CVG1` via Heimdall (`BOOT`, `RECOVERY`, `SYSTEM`, `CACHE`, `HIDDEN`, `USERDATA`)
- [x] Extract & preserve original SM-N9208 NXP NFC config files
- [x] Shallow-clone `android_kernel_samsung_universal7420` & inspect `noblelte` defconfig/DTS for `CONFIG_NFC_PN547` (see [`docs/PN547_KERNEL_FINDINGS.md`](./docs/PN547_KERNEL_FINDINGS.md))
- [x] Compile patched `Image` (22 MB) + `exynos7420-noblelte_uni_open_09.dtb` (187 KB) with `CONFIG_NFC_PN547=y`, `CONFIG_NFC_PN547_LDO_CONTROL=y`, `sec-nfc` disabled, and `pn547@2B` verified inside compiled DTB
- [x] Boot LineageOS 20.0 (`noblelte`) with patched kernel & verify **live NXP PN548AD hardware** (`/dev/pn547` bound to `5-002b`, `CORE_RESET` OK, `CORE_INIT` FW `10.01.22`, `RF_DISCOVER` `status=0` — see [`docs/PN547_LIVE_PROOF.md`](./docs/PN547_LIVE_PROOF.md))
- [x] Replace Samsung userspace HAL (`nfc_nci_sec.so`) with NXP NFC 1.2 HAL (`nxp.android.hardware.nfc@1.2-service` + `nfc_nci_nxpsn.so` + `vendor.samsung.hardware.nfc@2.0.so` from `TheMuppets/proprietary_vendor_samsung_a73xq` `lineage-20`, merged `libnfc-nxp.conf`, `libnfc-nci.conf`, and Stock `libpn548ad_fw.so`)
- [x] Add 64-bit `ioctl` compatibility (`case 0x4008e901U:`) in `drivers/nfc/pn547.c` → **`mState=on`**, **`> Polling Loop Started`**, **`NFA_RF_DISCOVERY_STARTED_EVT: status = 0`** ✅
- [ ] Verify physical card reading (Indonesian e-money: Mandiri e-money, Flazz, TapCash, Brizzi)

> **Warning:** Never enable `CONFIG_SEC_NFC` and `CONFIG_NFC_PN547` simultaneously in the Exynos 7420 kernel - they share GPIO/IRQ lines and will kernel panic.

---

## Privacy & Safety

This repository intentionally excludes personal backups (`backup_sdcard/`), full Samsung firmware dumps (`firmware/`), large proprietary binary blobs, device serials, and any credentials.
