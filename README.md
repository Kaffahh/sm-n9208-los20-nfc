# SM-N9208 Note 5: Fix NXP PN548AD NFC on LineageOS 20.0 (Android 13)

This repository provides a tested kernel patch, boot image repacker, and NFC configuration files to get **NFC working on the Samsung Galaxy Note 5 (SM-N9208, Exynos 7420)** running **LineageOS 20.0 (`noblelte`, Android 13)**.

Unified `noblelte` LineageOS 20 builds target the SM-N920C, which uses a Samsung `S3FWRN5` NFC chip (`sec-nfc`). The **SM-N9208** uses an **NXP PN548AD** chip (`/dev/pn547`) instead, so NFC fails out of the box.

## What Works and What Does Not

| Feature | Status | Notes |
| :--- | :--- | :--- |
| LineageOS 20.0 (`20260409-UNOFFICIAL-noblelte`) | Working | Tested with `MindTheGapps_Legacy-13.0.0-arm64` |
| NFC hardware (`/dev/pn547` on I2C `5-002b`) | Working | HW `0x38`, FW `10.01.22` |
| NFC toggle in Settings (`mState=on`) | Working | Uses NXP 1.2 HAL + 64-bit ioctl fix |
| Reading e-money cards | Working | Tested with Mandiri e-money, BCA Flazz, and KMT KRL |
| Host Card Emulation (HCE) | Working | Tested with GoPay QRIS Tap (`nfc_payment_foreground=1`) |
| CPU thermal tuning | Included | Caps `cpu0` at 1.2 GHz and `cpu4` at 1.5 GHz on boot |
| Heart Rate Sensor (HRM) | Not working | Requires proprietary Samsung Health framework |

> Note: This repo does **not** include a prebuilt ROM, prebuilt `boot.img`, or proprietary `.so` blobs. You must download the ROM, pull `libpn548ad_fw.so` from your own SM-N9208 stock firmware, and pull the three ARM64 HAL files listed in Step 5.

## Prerequisites

**Device:**
- Samsung Galaxy Note 5 **SM-N9208** (already on bootloader `U5`, e.g. `N9208XXU5CVG1`)
- USB data cable plugged directly into your PC

**Host PC (Linux):**
- `git`, `python3`, `unzip`, `adb`, `heimdall`, `make`
- `aarch64-linux-gnu-gcc` and `dtc` (device tree compiler)

**Files to download yourself:**
- LineageOS 20.0 ROM: [fakemanoan/LineageOS-Releases](https://github.com/fakemanoan/LineageOS-Releases) (`lineage-20.0-20260409-UNOFFICIAL-noblelte.zip`)
- TWRP Recovery: `TWRP_3.7.0-9.0-3-fakeman_noblelte.img` (from fakemanoan's TWRP page)
- Optional Google Play Store: [MindTheGapps 13.0 ARM64](https://github.com/MindTheGapps/13.0.0-arm64/releases) (`MindTheGapps_Legacy-13.0.0-arm64-*.zip`)

## Step-by-Step Guide

### Step 1: Back Up Your Data and `libpn548ad_fw.so`

If your phone is still running **Stock Android 7.0 SM-N9208**, back up your personal files first and pull the original NXP firmware blob before wiping:

```bash
adb pull /system/vendor/firmware/libpn548ad_fw.so ./libpn548ad_fw.so
md5sum libpn548ad_fw.so
# Tested file: 38031 bytes, MD5 5c269aadfc82ad987d6a27775a282358
```

### Step 2: Clone and Build the Patched Kernel

The Linux 3.10 kernel Makefile fails if your path contains spaces. Clone the kernel source into a directory **without spaces** (for example `~/n5k-kernel`):

```bash
git clone --depth 1 --single-branch --branch lineage-20 \
  https://github.com/samsungexynos7420/android_kernel_samsung_universal7420.git ~/n5k-kernel

cd ~/n5k-kernel
git apply /path/to/sm-n9208-los20-nfc/patches/0001-kernel-noblelte-uni-pn547.patch

make O=out ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- exynos7420-noblelte_defconfig
make O=out ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j$(nproc) dtbs Image
```

Expected outputs:
- `~/n5k-kernel/out/arch/arm64/boot/Image`
- `~/n5k-kernel/out/arch/arm64/boot/dts/exynos7420-noblelte_uni_open_09.dtb`

> **Warning:** Never enable `CONFIG_SEC_NFC` and `CONFIG_NFC_PN547` at the same time in the Exynos 7420 kernel. They share GPIO/IRQ lines and will cause a kernel panic.

### Step 3: Repack the LineageOS 20 `boot.img`

Extract `boot.img` from the LineageOS 20 zip, then replace only its kernel and DTB (keeping the original ramdisk, `DTBH` metadata, and `SEANDROIDENFORCE` trailer):

```bash
unzip lineage-20.0-20260409-UNOFFICIAL-noblelte.zip boot.img -d ./los20_build

python3 tools/repack_boot_pn547.py \
  ./los20_build/boot.img \
  ~/n5k-kernel/out/arch/arm64/boot/Image \
  ~/n5k-kernel/out/arch/arm64/boot/dts/exynos7420-noblelte_uni_open_09.dtb \
  ./los20_build/boot-los20-pn547.img
```

### Step 4: Flash TWRP, LineageOS 20, GApps, and the Patched `boot.img`

1. Reboot the phone to Download Mode (`adb reboot download`, or hold `Vol Down + Home + Power` then press `Vol Up`).
2. Flash TWRP without auto-reboot so stock ROM does not overwrite it:
   ```bash
   heimdall flash --RECOVERY /path/to/TWRP_3.7.0-9.0-3-fakeman_noblelte.img --no-reboot
   ```
3. Hold `Vol Down + Home + Power` until the screen turns black, then immediately switch to `Vol Up + Home + Power` to boot into TWRP. Swipe to allow modifications if prompted.
4. Wipe partitions and push the zips:
   ```bash
   adb shell "twrp wipe cache && twrp wipe dalvik && twrp wipe system && twrp wipe data"
   adb push lineage-20.0-20260409-UNOFFICIAL-noblelte.zip /sdcard/los20.zip
   adb shell "twrp install /sdcard/los20.zip"
   ```
5. (Optional) Install MindTheGapps for Google Play Store:
   ```bash
   adb push MindTheGapps_Legacy-13.0.0-arm64-*.zip /sdcard/gapps.zip
   adb shell "twrp install /sdcard/gapps.zip"
   ```
6. Flash the patched boot image and verify the write:
   ```bash
   adb push ./los20_build/boot-los20-pn547.img /tmp/boot-los20-pn547.img
   adb shell "dd if=/tmp/boot-los20-pn547.img of=/dev/block/by-name/BOOT bs=4096 && sync"
   adb reboot
   ```
7. During the first-boot LineageOS setup wizard, **uncheck** `"Update Lineage Recovery alongside the OS"` so TWRP stays intact.
8. Enable **USB debugging** and **Rooted debugging** in Developer options.

### Step 5: Deploy the NXP 1.2 NFC HAL and Configs

Download these three ARM64 files from `TheMuppets/proprietary_vendor_samsung_a73xq` (branch `lineage-20`):
- `proprietary/vendor/bin/hw/nxp.android.hardware.nfc@1.2-service`
- `proprietary/vendor/lib64/nfc_nci_nxpsn.so`
- `proprietary/vendor/lib64/vendor.samsung.hardware.nfc@2.0.so`

Then push the HAL, your `libpn548ad_fw.so` from Step 1, and the configs from this repo:

```bash
adb root && sleep 2 && adb remount

adb shell "mkdir -p /vendor/firmware/nfc /data/vendor/nfc && chown nfc:nfc /data/vendor/nfc && chmod 770 /data/vendor/nfc"
adb shell "setprop ctl.stop nfc_hal_service"

adb push nfc_nci_nxpsn.so /vendor/lib64/nfc_nci_nxpsn.so
adb push vendor.samsung.hardware.nfc@2.0.so /vendor/lib64/vendor.samsung.hardware.nfc@2.0.so
adb push nxp.android.hardware.nfc@1.2-service /vendor/bin/hw/android.hardware.nfc@1.2-service.exynos7420

adb push libpn548ad_fw.so /vendor/lib64/libpn548ad_fw.so
adb push libpn548ad_fw.so /vendor/firmware/nfc/libpn548ad_fw.so

adb push nfc_backup_n9208/etc/libnfc-nxp-merged.conf /vendor/etc/libnfc-nxp.conf
adb push nfc_backup_n9208/etc/libnfc-nci-los20.conf /vendor/etc/libnfc-nci.conf

adb shell "chmod 644 /vendor/lib64/nfc_nci_nxpsn.so /vendor/lib64/vendor.samsung.hardware.nfc@2.0.so /vendor/lib64/libpn548ad_fw.so /vendor/firmware/nfc/libpn548ad_fw.so /vendor/etc/libnfc-nxp.conf /vendor/etc/libnfc-nci.conf"
adb shell "chmod 755 /vendor/bin/hw/android.hardware.nfc@1.2-service.exynos7420"
adb shell "restorecon -RF /vendor/lib64 /vendor/bin/hw /vendor/firmware /vendor/etc/libnfc-nxp.conf /vendor/etc/libnfc-nci.conf"

adb shell "setprop ctl.start nfc_hal_service; killall com.android.nfc || true"
sleep 4
adb shell "svc nfc enable"
```

### Step 6: Optional Thermal Tuning (Recommended)

Exynos 7420 runs hot on custom ROMs. To cap the CPU max frequency automatically on every boot (`cpu0` at 1.2 GHz, `cpu4` at 1.5 GHz) and speed up UI animations:

```bash
adb root && sleep 2 && adb remount
adb push configs/init.n9208.tuning.rc /vendor/etc/init/init.n9208.tuning.rc
adb shell "chmod 644 /vendor/etc/init/init.n9208.tuning.rc && restorecon /vendor/etc/init/init.n9208.tuning.rc"
adb shell "settings put global window_animation_scale 0.5"
adb shell "settings put global transition_animation_scale 0.5"
adb shell "settings put global animator_duration_scale 0.5"
```

Both NFC config files in this repo already use quiet log levels (`NXPLOG_*_LOGLEVEL=0x01`, `APPL_TRACE_LEVEL=0x00`, `PROTOCOL_TRACE_LEVEL=0x00`) to avoid unnecessary CPU and battery drain.

### Step 7: Optional Default Contactless Payment App (HCE / QRIS Tap)

If Settings keeps reverting your default payment app back to Google Pay, set it once via ADB (example for GoPay QRIS Tap):

```bash
adb shell settings put secure nfc_payment_default_component com.gojek.gopay/com.gopay.payment.nfc.PaymentNfcPlugin
adb shell settings put secure nfc_payment_foreground 1
```

This persists across normal reboots. If you are away from a PC and ever need to re-run it, you can use **Shizuku + aShell** (or **LADB**) over Android 13 Wireless Debugging without root.

## Verify Everything Works

```bash
adb shell "ls -la /dev/pn547"
adb shell "dumpsys nfc | grep -E 'mState=|mScreenState='"
```

Expected output:
- `/dev/pn547` exists (owned by `nfc:nfc`) and `/dev/sec-nfc` does **not** exist.
- `mState=on`

You can now test reading an e-money card using apps like **eSaldo Info** or **GoPay**.

## Important Notes on Updates and Stock Recovery

- **Normal reboot:** All NFC fixes, CPU caps, animation scales, and payment defaults persist automatically.
- **Updating LineageOS 20:** Flashing a new ROM zip overwrites `BOOT` and `/vendor`. Repeat Steps 4 (step 6 only), 5, and 6 after updating.
- **Going back to Stock Android 7.0:** See [`CHECKLIST_SM-N9208.md`](./CHECKLIST_SM-N9208.md) and [`debloat_n9208.sh`](./debloat_n9208.sh) (rootless ADB debloat script that keeps NFC, S-Pen, and Samsung Health intact).

## Why Each Fix Is Needed

1. **Kernel DTS & config (`patches/0001-kernel-noblelte-uni-pn547.patch`):** Disables `CONFIG_SEC_NFC`, enables `CONFIG_NFC_PN547=y` and `CONFIG_NFC_PN547_LDO_CONTROL=y`, swaps `sec-nfc@27` for `pn547@2B` in `exynos7420-noblelte_uni_open_09.dts`, and fixes an old GAS directive in `arch/arm64/mm/proc.S` for modern GCC.
2. **64-bit `ioctl` (`drivers/nfc/pn547.c`):** The Android 13 NXP HIDL service sends `0x4008e901` (`_IOW(0xE9, 0x01, long)`). Adding `case 0x4008e901U:` next to `PN547_SET_PWR` lets the HAL power-cycle the chip properly.
3. **MIFARE protocol mapping (`libnfc-nxp-merged.conf`):** Dual-interface Indonesian e-money cards expose both `0x04` (ISO-DEP) and `0x80` (MIFARE Classic). Setting `NFA_PROPRIETARY_CFG={05, FF, FF, 06, 81, 80, 77, 74, F4}` prevents `0x80` from being misclassified as P2P. Setting `POLLING_TECH_MASK=0x03` and `P2P_LISTEN_TECH_MASK=0x00` in `libnfc-nci-los20.conf` keeps polling focused on ISO-14443 A/B.
4. **Extended APDU length (`libnfc-nxp-merged.conf`):** Setting `ISO_DEP_MAX_TRANSCEIVE=0xFEFF` inside `/vendor/etc/libnfc-nxp.conf` fixes `Transceive length exceeds supported maximum` on Mandiri e-money and BCA Flazz. Do **not** put this key in `libnfc-nci.conf`, or `com.android.nfc` will abort with `Check failed: !hasKey(key)`.

## Repository Structure

| Path | Description |
| :--- | :--- |
| [`patches/0001-kernel-noblelte-uni-pn547.patch`](./patches/0001-kernel-noblelte-uni-pn547.patch) | Kernel patch for `CONFIG_NFC_PN547`, `pn547@2B` DTS, `0x4008e901U` ioctl, and `proc.S` |
| [`tools/repack_boot_pn547.py`](./tools/repack_boot_pn547.py) | Repacks LineageOS 20 `boot.img` preserving ramdisk, `DTBH`, and `SEANDROIDENFORCE` |
| [`nfc_backup_n9208/etc/libnfc-nxp-merged.conf`](./nfc_backup_n9208/etc/libnfc-nxp-merged.conf) | Merged SM-N9208 NXP base + RF config + `NFA_PROPRIETARY_CFG` + `ISO_DEP_MAX_TRANSCEIVE=0xFEFF` |
| [`nfc_backup_n9208/etc/libnfc-nci-los20.conf`](./nfc_backup_n9208/etc/libnfc-nci-los20.conf) | NCI config with pure ISO-14443 A/B polling, P2P disabled, and quiet trace levels |
| [`configs/init.n9208.tuning.rc`](./configs/init.n9208.tuning.rc) | Persistent boot-time CPU frequency cap (`1.2 GHz` / `1.5 GHz`) |
| [`docs/PN547_KERNEL_FINDINGS.md`](./docs/PN547_KERNEL_FINDINGS.md) | Notes from inspecting the Exynos 7420 kernel tree |
| [`docs/PN547_LIVE_PROOF.md`](./docs/PN547_LIVE_PROOF.md) | Raw `nfcprobe` and `dumpsys nfc` logs from the working SM-N9208 |
| [`CHECKLIST_SM-N9208.md`](./CHECKLIST_SM-N9208.md) | Stock Android 7.0 (`N9208XXU5CVG1`) recovery checklist |
| [`debloat_n9208.sh`](./debloat_n9208.sh) | Rootless ADB debloat script for Stock Android 7.0 |

## Credits

- [yaxiaiyuting/zerofltectc-los20-fix](https://github.com/yaxiaiyuting/zerofltectc-los20-fix) for PN548AD LineageOS 20 reference patches, `nfcprobe`, and `NFA_PROPRIETARY_CFG` documentation
- [samsungexynos7420/android_kernel_samsung_universal7420](https://github.com/samsungexynos7420/android_kernel_samsung_universal7420) for the `lineage-20` kernel source
- [fakemanoan/LineageOS-Releases](https://github.com/fakemanoan/LineageOS-Releases) for LineageOS 20.0 and TWRP builds for `noblelte`
- [TheMuppets/proprietary_vendor_samsung_a73xq](https://github.com/TheMuppets/proprietary_vendor_samsung_a73xq) for the `lineage-20` NXP 1.2 NFC HIDL service binaries

## Privacy

Personal backups, full Samsung firmware dumps, large proprietary `.so` blobs, device serial numbers, and credentials are intentionally excluded from this repository.
