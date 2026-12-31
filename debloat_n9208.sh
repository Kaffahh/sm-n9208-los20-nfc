#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Safe ADB Debloat Script untuk Samsung Galaxy Note 5 (SM-N9208) - Stock 7.0
# Menggunakan: pm uninstall -k --user 0 (tanpa root, aman buat NFC & e-money)
#
# SENGAJA DIPERTAHANKAN (TIDAK DISENTUH):
# - NFC (com.android.nfc, com.sec.android.app.nfctest, NXP/SEC NFC services)
# - Sensor Detak Jantung & Samsung Health (com.sec.android.app.shealth, health service)
# - Google Play Services, Play Store, WebView (wajib untuk m-banking & e-money)
# - Telepon, SMS, Dual-SIM / RIL, SystemUI, S-Pen core
# - Galaxy Store (com.sec.android.app.samsungapps) -> jaga-jaga update plugin Health
#
# Restore paket jika butuh:
#   adb shell cmd package install-existing <nama.paket>
# ==============================================================================

if ! command -v adb >/dev/null 2>&1; then
  echo "[ERROR] adb tidak ditemukan. Install android-tools / adb terlebih dahulu."
  exit 1
fi

echo "==> Mengecek perangkat ADB..."
adb wait-for-device

MODEL="$(adb shell getprop ro.product.model | tr -d '\r')"
ANDROID_VER="$(adb shell getprop ro.build.version.release | tr -d '\r')"
echo "    Model  : ${MODEL}"
echo "    Android: ${ANDROID_VER}"

if [[ "${MODEL}" != *"N9208"* ]]; then
  echo "[PERINGATAN] Model terdeteksi '${MODEL}', bukan SM-N9208!"
  read -r -p "Tetap lanjutkan? (ketik 'ya' untuk lanjut): " CONFIRM
  if [[ "${CONFIRM}" != "ya" ]]; then
    echo "Dibatalkan."
    exit 0
  fi
fi

# Daftar paket aman untuk dihapus (user 0) pada Stock TouchWiz Nougat
PACKAGES=(
  # --- Bloatware Microsoft ---
  "com.microsoft.office.word"
  "com.microsoft.office.excel"
  "com.microsoft.office.powerpoint"
  "com.microsoft.office.onenote"
  "com.microsoft.skydrive"
  "com.skype.raider"

  # --- Bloatware Facebook ---
  "com.facebook.katana"
  "com.facebook.system"
  "com.facebook.appmanager"
  "com.facebook.services"

  # --- Bloatware Samsung (tidak mengganggu NFC / HRM / S-Pen) ---
  "com.samsung.android.svoice"
  "com.sec.android.app.sbrowser"
  "com.samsung.android.app.memo"
  "com.samsung.android.voc"
  "com.samsung.android.game.gamehome"
  "com.samsung.android.game.gametools"
  "com.samsung.android.game.gos"
  "com.samsung.android.hmt.vrsvc"
  "com.samsung.android.hmt.vrshell"
  "com.samsung.android.app.vrsetupwizardstub"
  "com.samsung.android.app.watchmanagerstub"
  "com.samsung.android.oneconnect"
  "com.sec.android.app.music"
  "com.sec.android.sidesync30"
  "com.sec.android.app.sconnect"
  "com.sec.android.widgetapp.ap.hero.accuweather"
  "com.sec.android.widgetapp.easymodecontactswidget"
  "com.sec.android.app.billing"
  "com.sec.android.app.sns3"
  "com.samsung.android.scloud"
  "com.samsung.android.email.provider"
  "com.samsung.android.allshare.service.fileshare"
  "com.samsung.android.allshare.service.mediashare"
  "com.samsung.android.beaconmanager"
  "com.samsung.android.app.assistantmenu"
  "com.samsung.android.app.spage"
  "com.sec.android.app.magnifier"
  "com.samsung.android.bixby.agent"
  "com.samsung.android.bixby.plmsync"
  "com.samsung.android.visionintelligence"
  "flipboard.boxer.app"
  "com.peel.app"
  "com.hancom.office.editor.hidden"

  # --- Bloatware Google (opsional: comment yang masih dipakai) ---
  "com.google.android.talk"
  "com.google.android.apps.plus"
  "com.google.android.music"
  "com.google.android.videos"
  "com.google.android.apps.books"
  "com.google.android.apps.magazines"
  "com.google.android.apps.tachyon"
  "com.google.android.apps.docs"
  "com.google.android.feedback"
  "com.google.android.printservice.recommendation"
)

echo ""
echo "==> Memulai debloat ${#PACKAGES[@]} kandidat paket..."
REMOVED=0
SKIPPED=0

for pkg in "${PACKAGES[@]}"; do
  if adb shell pm list packages "${pkg}" | tr -d '\r' | grep -qx "package:${pkg}"; then
    if adb shell pm uninstall -k --user 0 "${pkg}" >/dev/null 2>&1; then
      echo "  [OK] Dihapus : ${pkg}"
      REMOVED=$((REMOVED + 1))
    else
      echo "  [!!] Gagal   : ${pkg}"
      SKIPPED=$((SKIPPED + 1))
    fi
  else
    SKIPPED=$((SKIPPED + 1))
  fi
done

echo ""
echo "==> Ringkasan: ${REMOVED} dihapus, ${SKIPPED} tidak terpasang/dilewati."

echo ""
read -r -p "Terapkan animasi 0.5x agar terasa lebih gesit? [y/N]: " APPLY_TWEAKS
if [[ "${APPLY_TWEAKS}" =~ ^[Yy]$ ]]; then
  adb shell settings put global window_animation_scale 0.5
  adb shell settings put global transition_animation_scale 0.5
  adb shell settings put global animator_duration_scale 0.5
  echo "  [OK] Skala animasi diubah ke 0.5x."
fi

echo ""
echo "Selesai! Disarankan restart HP sekali, lalu cek NFC & Sensor Detak Jantung."
