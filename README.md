# Aplikasi Wakaf Pesantren (Flutter + PHP + MySQL)

Aplikasi mobile pengelolaan wakaf pondok pesantren untuk dua peran:

- **Wakif (donatur):** melihat program wakaf, berwakaf (dengan atau tanpa akun), transfer dengan kode unik, unggah bukti transfer, konfirmasi via WhatsApp, riwayat wakaf, serta sertifikat wakaf PDF.
- **Nazhir/Admin:** dasbor penerimaan, verifikasi atau tolak transaksi, catat wakaf tunai, kelola program dan kabar penyaluran, inventaris aset wakaf (No. AIW, sertifikat), rekening, kategori, pengguna, pengaturan lembaga, serta laporan PDF per periode.

```
wakaf_pesantren/
  backend/
    api/                 -> unggah folder ini ke hosting
      index.php          -> router REST API (index.php?r=rute)
      config.php         -> ISI DATA DATABASE DI SINI
      lib/               -> logika API (terlindungi .htaccess)
      uploads/           -> foto program, bukti transfer, aset
    database/
      wakaf_pesantren.sql -> skema + data awal
  mobile/                -> proyek Flutter
    lib/config.dart      -> ISI ALAMAT API DI SINI
```

## 1. Pasang server (hosting cPanel / VPS)

Kebutuhan: PHP 7.4 atau lebih baru (disarankan 8.x) dengan ekstensi `pdo_mysql` dan `gd`, MySQL 5.7+ atau MariaDB 10.3+, dan HTTPS (SSL gratis Let's Encrypt/AutoSSL).

1. **Buat database.** cPanel > MySQL Databases: buat database, buat user, lalu tambahkan user ke database dengan **All Privileges**.
2. **Impor tabel.** cPanel > phpMyAdmin > pilih database > tab **Import** > pilih `backend/database/wakaf_pesantren.sql` > Go.
3. **Unggah API.** Unggah folder `backend/api` ke `public_html/wakaf/api` (boleh lokasi lain).
4. **Isi konfigurasi.** Edit `config.php`: `DB_NAME`, `DB_USER`, `DB_PASS` (dan `DB_HOST` bila bukan `localhost`).
5. **Izin folder.** Pastikan folder `uploads` dapat ditulis (permission 755; bila gagal unggah, coba 775).
6. **Uji.** Buka di browser: `https://domainanda.id/wakaf/api/index.php?r=ping`
   Hasil yang benar: `{"success":true,"data":{"app":"Wakaf Pesantren API",...}}`
   Lalu `...index.php?r=programs` harus menampilkan 4 program contoh.

## 2. Jalankan aplikasi Flutter

Kebutuhan: Flutter SDK 3.22 atau lebih baru dan Android Studio (Android SDK).

```bash
cd mobile
./setup.sh          # Windows: setup.bat
```

Skrip tersebut membuat folder platform Android/iOS (file yang sudah ada tidak ditimpa, termasuk `AndroidManifest.xml` yang sudah berisi izin INTERNET) lalu mengunduh paket.

Kemudian edit `mobile/lib/config.dart`:

```dart
const String apiBaseUrl = 'https://domainanda.id/wakaf/api/index.php';
```

Jalankan dan bangun APK:

```bash
flutter run                      # uji di HP/emulator
flutter build apk --release      # hasil: build/app/outputs/flutter-apk/app-release.apk
```

Untuk Play Store gunakan `flutter build appbundle` dan atur signing key sesuai dokumentasi Flutter.

**iOS (opsional):** tambahkan ke `ios/Runner/Info.plist` kunci `NSPhotoLibraryUsageDescription` dan `NSCameraUsageDescription` (untuk unggah bukti transfer), serta `LSApplicationQueriesSchemes` berisi `https`, `tel`, `mailto`.

## 3. Login pertama

| Email | Password |
|---|---|
| `admin@wakaf.id` | `admin123` |

**Segera ganti password** melalui menu Akun > Ganti Password, lalu ubah data lembaga, nazhir, rekening, dan nomor WhatsApp di **Panel Nazhir > Pengaturan** dan **Rekening**. Program contoh dapat diubah atau diganti status menjadi "selesai".

## 4. Alur kerja

1. Wakif memilih program, mengisi nominal dan niat (bisa atas nama orang tua/almarhum), lalu menyetujui ikrar.
2. Sistem membuat kode transaksi (`WKF...`) dan jumlah transfer dengan kode unik 1 s.d. 499 rupiah agar mudah dicocokkan.
3. Wakif mentransfer, mengunggah foto bukti, dan dapat konfirmasi via WhatsApp.
4. Admin memeriksa mutasi rekening, lalu menekan **Verifikasi** (jumlah diterima dapat disesuaikan) atau **Tolak** dengan alasan.
5. Setelah terverifikasi, dana masuk ke progres program dan wakif dapat mengunduh **Sertifikat Wakaf** PDF.
6. Admin melaporkan penggunaan dana melalui **Kabar & Laporan Penyaluran** di tiap program; nilai penyaluran tampil di aplikasi dan laporan.

Wakif tanpa akun tetap bisa berwakaf; kode transaksinya tersimpan di perangkat dan otomatis dipindahkan ke akun bila kemudian mendaftar/masuk.

## 5. Daftar endpoint API

Semua dipanggil sebagai `index.php?r=<rute>`. Autentikasi memakai header `Authorization: Bearer <token>` (cadangan: `X-Auth-Token`).

| Metode | Rute | Akses | Fungsi |
|---|---|---|---|
| GET | `info` | publik | pengaturan, rekening, kategori, statistik |
| GET | `programs`, `program&id=` | publik | daftar dan detail program (kabar, doa wakif) |
| GET | `assets` | publik | aset wakaf (transparansi) |
| POST | `auth/register`, `auth/login`, `auth/logout` | publik | akun |
| GET/POST | `auth/me`, `auth/profile`, `auth/password` | login | profil |
| POST | `donations/create`, `donations/upload` | publik | buat transaksi, unggah bukti |
| GET | `donation&kode=`, `donations/mine` | publik/login | status, riwayat |
| GET | `admin/dashboard`, `admin/donations`, `admin/report` | admin | dasbor, transaksi, laporan |
| POST | `admin/donations/verify`, `.../manual`, `.../delete` | admin | verifikasi, catat tunai |
| POST | `admin/programs/save`, `admin/updates/save`, `admin/assets/save` (+ `/delete`) | admin | kelola data |
| GET/POST | `admin/banks`, `admin/categories/*`, `admin/users`, `admin/settings/save` | admin | master data |

## 6. Keamanan dan catatan

- Password disimpan dengan bcrypt; token login acak 64 karakter, berlaku 30 hari.
- `config.php`, folder `lib`, dan skrip di folder `uploads` diblokir dari akses web melalui `.htaccess` (Apache/LiteSpeed). Pada Nginx, tambahkan aturan serupa secara manual.
- Unggahan hanya menerima gambar JPG/PNG/WEBP maks. 5 MB.
- Gunakan HTTPS di server produksi. `usesCleartextTraffic` di manifest Android hanya untuk uji lokal via HTTP; dapat dihapus setelah server memakai HTTPS.
- Sertifikat PDF memakai font standar (huruf Latin). Nama dengan aksara Arab/non-Latin perlu font tambahan.
- Sertifikat dari aplikasi ini adalah bukti penerimaan yang diterbitkan nazhir. Untuk wakaf uang, Sertifikat Wakaf Uang resmi diterbitkan oleh LKS-PWU sesuai UU No. 41 Tahun 2004 dan PP No. 42 Tahun 2006; pastikan nazhir terdaftar di BWI.
- Pembayaran memakai transfer manual dan verifikasi admin. Integrasi payment gateway (mis. Midtrans/Xendit untuk QRIS/VA otomatis) dapat ditambahkan kemudian.
