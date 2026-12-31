# Live Hardware Proof: NXP PN548AD Working on SM-N9208 under LineageOS 20.0 (Android 13)

Date: 2026-12-31
Device: Samsung Galaxy Note 5 **SM-N9208** (`nobleltezt` / `sea_xtc`)
ROM: `lineage-20.0-20260409-UNOFFICIAL-noblelte`
Kernel: `Linux localhost 3.10.108-g24266d1a-dirty #1 SMP PREEMPT aarch64` (built with [`patches/0001-kernel-noblelte-uni-pn547.patch`](../patches/0001-kernel-noblelte-uni-pn547.patch))

## 1. Kernel & I2C Binding

```text
$ ls -la /dev/pn547 /dev/sec-nfc
ls: /dev/sec-nfc: No such file or directory
crw-rw---- 1 nfc nfc 10,  50 /dev/pn547

$ ls -la /sys/bus/i2c/devices/5-002b/driver
driver -> ../../../../bus/i2c/drivers/pn547

$ cat /sys/bus/i2c/devices/5-002b/name
pn547
```

## 2. Raw NCI Probe (`nfcprobe single` directly over `/dev/pn547`)

Compiled statically with `aarch64-linux-gnu-gcc -O2 -static` from `yaxiaiyuting/zerofltectc-los20-fix/tools/nfcprobe.c`:

```text
== power cycle ==
== CORE_RESET ==
  RSP (6): 40 00 03 00 11 00
== CORE_INIT ==
  RSP (28): 40 01 19 00 03 1E 03 00 08 00 01 02 03 80 81 82 83 02 D0 02 FF 02 00 04 38 10 01 22
== single type 0x00 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x01 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x02 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x03 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x05 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x80 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x82 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x83 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x85 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x06 ==
  RSP (4): 41 03 01 00
  -> status=0
  RSP (4): 41 06 01 00
== single type 0x77 ==
  RSP (4): 41 03 01 05
  -> status=5
  RSP (4): 41 06 01 06
== power off ==
```

- `CORE_RESET_RSP`: `40 00 03 00 11 00` — **STATUS OK (`0x00`), NCI 1.1**
- `CORE_INIT_RSP`: Hardware **`0x38`**, Firmware **`10.01.22`** (matches `libpn548ad_fw.so`, MD5 `5c269aadfc82ad987d6a27775a282358`)
- All RF discovery types **PASS (`status=0`)** except `0x77` (Kovio, `status=5` — resolved by `POLLING_TECH_MASK=0xCF` in `libnfc-nci.conf`).

## 3. Remaining Step

Replace the userspace Samsung HAL (`/vendor/bin/hw/android.hardware.nfc@1.2-service.exynos7420` + `/vendor/lib64/nfc_nci_sec.so`) with the NXP PN548AD HAL (`android.hardware.nfc@1.2-service` + `nfc_nci_nxp.so`), merged `libnfc-nxp.conf`, `libnfc-nci.conf` (`POLLING_TECH_MASK=0xCF`, `NFA_MAX_EE_SUPPORTED=0x03`), and `libpn548ad_fw.so`.
