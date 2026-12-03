@echo off
REM Membuat folder platform (android/ios) tanpa menimpa file yang sudah ada, lalu mengunduh paket.
call flutter create --org id.pesantren --project-name wakaf_pesantren --platforms android,ios .
call flutter pub get
echo.
echo Selesai. Ubah apiBaseUrl di lib\config.dart, lalu jalankan: flutter run
pause
