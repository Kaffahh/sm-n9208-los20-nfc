# Checklist Flashing & Optimasi Samsung Galaxy Note 5 (SM-N9208)

Target: **Stock Android 7.0 Nougat resmi (XID - Indonesia)** tanpa root, semua fitur hidup (**NFC / e-money, Sensor Detak Jantung, Dual-SIM**), suhu adem, baterai hemat, performa enteng buat baca manhwa & e-money.

---

## Tahap 1: Persiapan & Download Firmware

1. **Backup data penting** (foto, dokumen, chat, akun) — proses kembali dari LineageOS 19 ke Stock **wajib clean wipe / hapus semua data**.
2. **Cas baterai minimal 60%** (disarankan 80%+).
3. **Download firmware resmi SM-N9208 (XID - Indonesia):**
   - Model: `SM-N9208`
   - Region / CSC: `XID` (Indonesia)
   - Build terakhir: `N9208XXU5CVG1` (Android 7.0 Nougat / Samsung Experience 8.0)
   - Sumber terpercaya: SamFw atau SamFrew (cari `SM-N9208 XID`).
   - > **Penting:** Build ini memakai **Bootloader Binary 5 (`U5`)**. Jangan flash firmware dengan binary lebih rendah (`U4`/`U3`/dst) karena akan gagal di Odin/Heimdall.
4. **Siapkan tool flashing:**
   - **Windows (paling gampang):** Odin3 v3.13.1 / v3.14.x + Samsung USB Driver.
   - **Linux:** `heimdall` (atau jalankan Odin lewat Windows/VM USB passthrough jika mau minim drama).

---

## Tahap 2: Flashing Stock ROM (Clean Flash)

1. Ekstrak file ZIP firmware. Kamu akan dapat file:
   - `BL_...tar.md5` (Bootloader)
   - `AP_...tar.md5` (System / Android OS)
   - `CP_...tar.md5` (Modem / RIL)
   - `CSC_...tar.md5` (bersih total — **pakai ini**, jangan `HOME_CSC`)
2. Matikan HP, lalu masuk ke **Download Mode**: tahan **Volume Down + Home + Power**, lalu tekan **Volume Up** untuk konfirmasi.
3. Colok kabel USB data yang bagus ke PC (jangan pakai USB hub murahan).
4. Di **Odin**:
   - Pastikan kotak `ID:COM` menyala biru/hijau (HP terdeteksi).
   - Masukkan file sesuai slot: `BL`, `AP`, `CP`, `CSC` (bukan `HOME_CSC`).
   - Di tab **Options**: pastikan **hanya** `Auto Reboot` dan `F. Reset Time` yang dicentang. **Jangan centang `Re-Partition`!**
   - Klik **Start** dan tunggu sampai muncul tulisan **PASS!** hijau (boot pertama bisa 5–10 menit).
5. *(Jika bootloop di logo Samsung setelah pindah dari LineageOS)*:
   - Masuk Stock Recovery (**Volume Up + Home + Power**).
   - Pilih **Wipe data/factory reset** -> **Yes**, lalu **Wipe cache partition**, lalu **Reboot system now**.

---

## Tahap 3: Cek Hardware Wajib Setelah Masuk Home

Sebelum install banyak aplikasi, tes dulu semua fungsi inti:
- [ ] **NFC:** Nyalakan NFC di Quick Settings, coba tempel kartu e-money (Mandiri/Flazz/TapCash/Brizzi) atau cek pakai aplikasi e-money.
- [ ] **Sensor Detak Jantung (HRM / SpO2):** Dial `*#0*#` -> pilih **Sensor** -> cek **HRM**, atau tes langsung lewat **Samsung Health**.
- [ ] **Dual-SIM & Sinyal:** Pastikan kedua slot SIM terdeteksi & data seluler lancar (tidak panas).
- [ ] **Google Play Services & WebView:** Update keduanya dari Play Store sampai versi terbaru yang didukung Android 7.0 (wajib biar m-banking & e-money tidak error).

---

## Tahap 4: Debloat Tanpa Root & Optimasi (ADB)

Jalankan script pendamping [debloat_n9208.sh](./debloat_n9208.sh) dari PC Linux:

1. Aktifkan **Developer Options**: `Settings > About phone > Software information >` tap **Build number** 7x.
2. Aktifkan **USB Debugging** di `Settings > Developer options`.
3. Hubungkan HP ke PC, izinkan popup *Allow USB debugging*.
4. Jalankan:
   ```bash
   chmod +x debloat_n9208.sh
   ./debloat_n9208.sh
   ```

> **Aman buat e-money & m-banking:** Script menggunakan `pm uninstall -k --user 0` (tanpa root), dan **tidak menyentuh** paket NFC, Samsung Health/HRM, S-Pen, Dual-SIM, Google Play Services, maupun WebView.
>
> **Cara mengembalikan paket** jika sewaktu-waktu butuh:
> ```bash
> adb shell cmd package install-existing <nama.paket>
> ```

---

## Tahap 5: Tuning Baterai, Suhu & Baca Manhwa

- **Animasi lebih gesit:** Script `debloat_n9208.sh` otomatis mengatur `window/transition/animator_duration_scale` ke `0.5x`.
- **Mode baca manhwa:**
  - Pakai **mode gelap / background hitam** (layar AMOLED Note 5 jauh lebih irit & adem di warna hitam).
  - Matikan *Auto-brightness* di dalam ruangan, jaga kecerahan di kisaran 25–45%.
  - Gunakan **Mid Power Saving** (CPU limiter 70% aktif) — buat baca manhwa & buka e-money tetap mulus, tapi Exynos 7420 jadi jauh lebih adem dan baterai awet.
- **Batasi background app:** Di `Settings > Device maintenance > Battery > Always sleeping apps`, masukkan app yang jarang dipakai supaya tidak diam-diam menguras baterai.
- **Cek kesehatan fisik baterai:** Note 5 adalah HP tahun 2015. Kalau setelah clean flash + debloat suhu sudah adem tapi persentase baterai masih terjun bebas (atau mati di 20–30%), berarti sel baterai fisiknya sudah *degraded* dan perlu diganti baru.
- **Catatan aplikasi di Android 7.0:**
  - Saat ini *Livin' by Mandiri* (min. Android 7.0), *Shopee* (min. Android 6.0), dan *Tokopedia* (min. Android 5.0) masih mendukung.
  - Simpan juga file APK cadangan versi stabil untuk aplikasi baca manhwa (mis. Mihon/Tachiyomi atau browser ringan) yang masih support Android 7.0.
