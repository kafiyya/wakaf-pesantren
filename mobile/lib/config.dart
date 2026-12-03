/// =============================================================
/// KONFIGURASI APLIKASI
/// Ganti [apiBaseUrl] dengan alamat file index.php API di server Anda,
/// atau kirim saat build via:
/// flutter build apk --release --dart-define=API_BASE_URL=https://domainanda.id/index.php
///
/// Contoh hosting: 'https://pesantrenanda.id/wakaf/api/index.php'
/// Uji lokal dengan emulator Android: 'http://10.0.2.2/wakaf/api/index.php'
/// =============================================================
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://wakaf-api-production-f778bd36.up.railway.app/api/index.php',
);
/// Nama aplikasi yang tampil di layar awal sebelum data lembaga dimuat.
const String appName = 'Wakaf Pesantren';
