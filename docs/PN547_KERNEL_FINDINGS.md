# Kernel Findings: Enabling NXP PN547/PN548AD NFC on SM-N9208 (`lineage-20`)

Kernel repo inspected:
- `samsungexynos7420/android_kernel_samsung_universal7420` (branch `lineage-20`)

## Root Cause Confirmed in Kernel Source

1. **`arch/arm64/configs/exynos7420-noblelte_defconfig`** currently enables Samsung NFC and disables NXP PN547:
   ```kconfig
   CONFIG_SEC_NFC=y
   CONFIG_SEC_NFC_PRODUCT_N5=y
   CONFIG_SEC_NFC_IF_I2C=y
   # CONFIG_NFC_PN547 is not set
   CONFIG_SEC_NFC_LDO_CONTROL=y
   ```
   > **Critical:** `CONFIG_SEC_NFC` and `CONFIG_NFC_PN547` MUST NOT be enabled together (shared GPIO/IRQ lines cause kernel panic).

2. **`arch/arm64/boot/dts/Makefile`** only builds `eur_open` (SM-N920C) DTBs for `CONFIG_BOARD_NOBLELTE`:
   ```makefile
   dtb-$(CONFIG_BOARD_NOBLELTE) += exynos7420-noblelte_eur_open_00.dtb ... _09.dtb
   ```
   It omits **`exynos7420-noblelte_sea_xtc_*.dts`** even though those exact SM-N9208 DTS files already exist in the tree!

3. **`arch/arm64/boot/dts/exynos7420-noblelte_sea_xtc_00..09.dts`** already defines the exact SM-N9208 NXP PN547/PN548AD node on `hsi2c@13670000`:
   ```dts
   hsi2c@13670000 {
       status = "okay";
       pn547@2B {
           compatible = "pn547";
           reg = <0x2B>;

           pinctrl-names = "default";
           pinctrl-0 = <&nfc_pn547_en &nfc_n5_firm &ese_pwr_req>;
           pn547,ven-gpio = <&gpf1 5 0>;
           pn547,firm-gpio = <&gpf5 4 0>;
           pn547,irq-gpio = <&gpa0 6 0>;
           pn547,clk_req-gpio = <&gpa2 6 0xf>;
           pn547,pwr_req = <&gpr2 0 0>;
           pn547,i2c_1p8 = "VDD20_1P8_AP";
       };
   };
   ```

## Required Changes for `boot.img` (PN548AD)

1. Update `exynos7420-noblelte_defconfig`:
   - `# CONFIG_SEC_NFC is not set`
   - `CONFIG_NFC_PN547=y`
   - `CONFIG_NFC_PN547_LDO_CONTROL=y`
   - Ensure `# CONFIG_BPF_UNPRIV_DEFAULT_OFF is not set` (avoids LineageOS 20 `system_server` BPF `abort()`).
2. Update `arch/arm64/boot/dts/Makefile`:
   - Point `CONFIG_BOARD_NOBLELTE` (or a new `SM-N9208` target) to `exynos7420-noblelte_sea_xtc_00..09.dtb`.
3. Confirm `drivers/nfc/pn547.c` builds cleanly against the `lineage-20` kernel toolchain (`aarch64-linux-gnu-gcc` / `clang` + `lld` + `dtc`).
4. Pair the resulting `boot.img` with:
   - NXP NFC HAL (`android.hardware.nfc@1.2-service` + `nfc_nci_nxp.so`, referencing `yaxiaiyuting/zerofltectc-los20-fix` patches `0001` & `0002`)
   - Merged `libnfc-nxp.conf` (from `nfc_backup_n9208/etc/libnfc-nxp.conf` + `libnfc-nxp_RF.conf`)
   - `NFA_MAX_EE_SUPPORTED=0x03` and `POLLING_TECH_MASK=0xCF` in `libnfc-nci.conf`
   - Stock SM-N9208 `libpn548ad_fw.so` (38031 bytes, MD5 `5c269aadfc82ad987d6a27775a282358`).
