#!/bin/sh
# Membuat folder platform (android/ios) tanpa menimpa file yang sudah ada, lalu mengunduh paket.
flutter create --org id.pesantren --project-name wakaf_pesantren --platforms android,ios .
flutter pub get
echo ""
echo "Selesai. Ubah apiBaseUrl di lib/config.dart, lalu jalankan: flutter run"
