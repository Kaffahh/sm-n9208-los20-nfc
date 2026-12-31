# SM-N9208 Note 5 — Working NXP PN548AD NFC on LineageOS 20.0 (Android 13)

Panduan lengkap, patch kernel, config, dan script untuk menghidupkan **NFC NXP `PN548AD` (`/dev/pn547`)** pada **Samsung Galaxy Note 5 (SM-N9208, Exynos 7420)** di **LineageOS 20.0 (Android 13)** — termasuk baca **Mandiri e-money**, **BCA Flazz**, **KMT KRL**, dan **GoPay QRIS Tap**.

> *English summary: Complete working fix for **SM-N9208** (Dual-SIM SEA/Taiwan) NFC (**NXP PN548AD / `/dev/pn547`**) on **LineageOS 20.0 (`noblelte`)**. Confirmed reading **Mandiri e-money**, **BCA Flazz**, **KMT KRL**, and enabling **GoPay QRIS Tap (HCE)**. Includes kernel patch, `boot.img` repacker, merged NFC configs, and thermal tuning.*

---

## Verified Status (2026-12-31)

| Feature | Status | Notes |
| :--- | :---: | :--- |
| LineageOS 20.0 (`20260409-UNOFFICIAL-noblelte`) | **Working ✅** | With `MindTheGapps_Legacy-13.0.0-arm64` |
| NFC Hardware (`/dev/pn547` @ I2C `5-002b`) | **Working ✅** | `CORE_RESET` OK, HW `0x38`, FW `10.01.22` |
| Android NFC Switch (`mState=on`) | **Working ✅** | Uses NXP 1.2 HAL + `0x4008e901U` 64-bit ioctl fix |
| **KMT KRL** | **Working ✅** | Read verified |
| **Mandiri e-money** | **Working ✅** | Requires `protocolMifare=0x80` + `ISO_DEP_MAX_TRANSCEIVE=0xFEFF` |
| **BCA Flazz** | **Working ✅** | Requires `ISO_DEP_MAX_TRANSCEIVE=0xFEFF` |
| **GoPay QRIS Tap (HCE)** | **Configured ✅** | `com.gojek.gopay/com.gopay.payment.nfc.PaymentNfcPlugin` |
| Thermal / CPU Tuning | **Applied ✅** | `cpu0` 1.2 GHz / `cpu4` 1.5 GHz + quiet NFC logs |
| Heart Rate Sensor (HRM) | ❌ Not in AOSP | Requires proprietary Samsung Health framework |

---

## Root Causes Found & Fixed

1. **Wrong NFC chip & DTB in `noblelte` builds**
   - Unified `noblelte` LineageOS 20 compiles `CONFIG_SEC_NFC=y` and hardcodes `sec-nfc@27` (Samsung `S3FWRN5`, SM-N920C) in `exynos7420-noblelte_uni_open_09.dts`.
   - SM-N9208 actually uses **NXP PN548AD (`/dev/pn547`)** at I2C **`0x2b`** (defined in `exynos7420-noblelte_sea_xtc_*.dts`).
   - **Fix:** Disable `CONFIG_SEC_NFC`, enable `CONFIG_NFC_PN547=y` + `CONFIG_NFC_PN547_LDO_CONTROL=y`, replace `sec-nfc@27` with `pn547@2B` in `exynos7420-noblelte_uni_open_09.dts`.
   - **Warning:** Never enable `CONFIG_SEC_NFC` and `CONFIG_NFC_PN547` simultaneously — they share GPIO/IRQ lines and will kernel panic.

2. **64-bit `ioctl` mismatch with Android 13 NXP HAL**
   - `nxp.android.hardware.nfc@1.2-service` invokes `_IOW(0xE9, 0x01, long)` (`0x4008e901`).
   - **Fix:** Add `case 0x4008e901U:` next to `case PN547_SET_PWR:` in `drivers/nfc/pn547.c` (included in [`patches/0001-kernel-noblelte-uni-pn547.patch`](./patches/0001-kernel-noblelte-uni-pn547.patch)).

3. **Dual-interface e-money cards misdetected as P2P (`is p2p`)**
   - Indonesian e-money cards expose both `protocol=0x04` (ISO-DEP) and `protocol=0x80` (MIFARE Classic).
   - **Fix:** Set `NFA_PROPRIETARY_CFG={05, FF, FF, 06, 81, 80, 77, 74, F4}` in `libnfc-nxp.conf` (mapping `0x80` to `protocolMifare`) and set `POLLING_TECH_MASK=0x03`, `P2P_LISTEN_TECH_MASK=0x00` in `libnfc-nci.conf`.

4. **`Transceive length exceeds supported maximum` on Mandiri e-money & BCA Flazz**
   - **Fix:** Add `ISO_DEP_MAX_TRANSCEIVE=0xFEFF` in **`/vendor/etc/libnfc-nxp.conf`** (NOT `libnfc-nci.conf`, which causes a duplicate-key abort with `getVendorConfig`).

---

## Step-by-Step Recipe

### 1. Build Patched Kernel (`Image` + `dtb`)
Clone `samsungexynos7420/android_kernel_samsung_universal7420` (branch `lineage-20`) into a path **without spaces**:
```bash
git apply patches/0001-kernel-noblelte-uni-pn547.patch
make O=out ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- exynos7420-noblelte_defconfig
make O=out ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j$(nproc) dtbs Image
```

### 2. Repack LineageOS 20 `boot.img`
Extract `boot.img` from `lineage-20.0-20260409-UNOFFICIAL-noblelte.zip`, then:
```bash
python3 tools/repack_boot_pn547.py boot.img \
  out/arch/arm64/boot/Image \
  out/arch/arm64/boot/dts/exynos7420-noblelte_uni_open_09.dtb \
  boot-los20-pn547.img
```

### 3. Flash via TWRP & Heimdall
- Flash `TWRP_3.7.0-9.0-3-fakeman_noblelte.img` to `RECOVERY` via `heimdall flash --RECOVERY ... --no-reboot`.
- Boot TWRP -> wipe `cache`, `dalvik`, `system`, `data` -> install `lineage-20.0-20260409-UNOFFICIAL-noblelte.zip` (and `MindTheGapps_Legacy-13.0.0-arm64-*.zip` for Play Store).
- Flash `boot-los20-pn547.img` to `/dev/block/by-name/BOOT`.
- **Important:** Do NOT check *"Update Lineage Recovery alongside the OS"* during first-boot setup.

### 4. Deploy NXP 1.2 HAL & Configs (requires `adb root` + `adb remount`)
Pull these 3 ARM64 blobs from `TheMuppets/proprietary_vendor_samsung_a73xq` (branch `lineage-20`):
- `proprietary/vendor/bin/hw/nxp.android.hardware.nfc@1.2-service` -> `/vendor/bin/hw/android.hardware.nfc@1.2-service.exynos7420` (`chmod 755`)
- `proprietary/vendor/lib64/nfc_nci_nxpsn.so` -> `/vendor/lib64/nfc_nci_nxpsn.so` (`chmod 644`)
- `proprietary/vendor/lib64/vendor.samsung.hardware.nfc@2.0.so` -> `/vendor/lib64/vendor.samsung.hardware.nfc@2.0.so` (`chmod 644`)

Pull `libpn548ad_fw.so` (`38031` bytes, MD5 `5c269aadfc82ad987d6a27775a282358`) from your own **Stock SM-N9208** firmware:
- `/vendor/lib64/libpn548ad_fw.so` and `/vendor/firmware/nfc/libpn548ad_fw.so` (`chmod 644`)

Push configs from this repo:
- `nfc_backup_n9208/etc/libnfc-nxp-merged.conf` -> `/vendor/etc/libnfc-nxp.conf` (`chmod 644`)
- `nfc_backup_n9208/etc/libnfc-nci-los20.conf` -> `/vendor/etc/libnfc-nci.conf` (`chmod 644`)
- `configs/init.n9208.tuning.rc` -> `/vendor/etc/init/init.n9208.tuning.rc` (`chmod 644`)

Create `/data/vendor/nfc` (`chown nfc:nfc`, `chmod 770`), run `restorecon -RF`, then restart `nfc_hal_service` and `com.android.nfc`.

### 5. Optional: Lock GoPay as Default QRIS Tap App
If Android Settings reverts Payment Default back to Google Pay:
```bash
adb shell settings put secure nfc_payment_default_component com.gojek.gopay/com.gopay.payment.nfc.PaymentNfcPlugin
adb shell settings put secure nfc_payment_foreground 1
```

---

## Repository Structure

| Path | Description |
| :--- | :--- |
| [`patches/0001-kernel-noblelte-uni-pn547.patch`](./patches/0001-kernel-noblelte-uni-pn547.patch) | Kernel patch (`CONFIG_NFC_PN547=y`, `pn547@2B` DTS, `0x4008e901U` ioctl, GCC `proc.S` fix). |
| [`tools/repack_boot_pn547.py`](./tools/repack_boot_pn547.py) | Repacks LineageOS 20 `boot.img` preserving ramdisk, `DTBH`, and `SEANDROIDENFORCE`. |
| [`nfc_backup_n9208/etc/libnfc-nxp-merged.conf`](./nfc_backup_n9208/etc/libnfc-nxp-merged.conf) | Merged SM-N9208 base + RF config + `NFA_PROPRIETARY_CFG` + `ISO_DEP_MAX_TRANSCEIVE=0xFEFF` (quiet log level `0x01`). |
| [`nfc_backup_n9208/etc/libnfc-nci-los20.conf`](./nfc_backup_n9208/etc/libnfc-nci-los20.conf) | Pure ISO-14443 A/B polling (`0x03`), P2P off (`0x00`), quiet trace levels (`0x00`). |
| [`configs/init.n9208.tuning.rc`](./configs/init.n9208.tuning.rc) | Persistent CPU thermal cap (`1.2 GHz` LITTLE / `1.5 GHz` BIG) on boot completion. |
| [`docs/PN547_KERNEL_FINDINGS.md`](./docs/PN547_KERNEL_FINDINGS.md) | Kernel DTS & defconfig investigation notes. |
| [`docs/PN547_LIVE_PROOF.md`](./docs/PN547_LIVE_PROOF.md) | Raw `nfcprobe` & `dumpsys nfc` hardware proof logs. |
| [`CHECKLIST_SM-N9208.md`](./CHECKLIST_SM-N9208.md) | Stock Android 7.0 (`N9208XXU5CVG1`) recovery checklist. |
| [`debloat_n9208.sh`](./debloat_n9208.sh) | Rootless ADB debloat script for Stock Android 7.0. |

---

## Credits & References

- [yaxiaiyuting/zerofltectc-los20-fix](https://github.com/yaxiaiyuting/zerofltectc-los20-fix) — PN548AD LineageOS 20 research, `nfcprobe`, and `NFA_PROPRIETARY_CFG` guidance.
- [samsungexynos7420/android_kernel_samsung_universal7420](https://github.com/samsungexynos7420/android_kernel_samsung_universal7420) — `lineage-20` kernel source.
- [fakemanoan/LineageOS-Releases](https://github.com/fakemanoan/LineageOS-Releases) — LineageOS 20.0 & TWRP builds for `noblelte`.
- [TheMuppets/proprietary_vendor_samsung_a73xq](https://github.com/TheMuppets/proprietary_vendor_samsung_a73xq) — `lineage-20` NXP 1.2 NFC HIDL service reference blobs.

## Privacy & Safety

This repository intentionally excludes personal backups (`backup_sdcard/`), full Samsung firmware dumps (`firmware/`), large proprietary binary blobs, device serials, and any credentials.
