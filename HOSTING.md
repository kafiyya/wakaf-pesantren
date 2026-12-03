# Panduan Hosting Backend Wakaf Pesantren

Dokumen ini merangkum 4 cara men-deploy backend PHP + MySQL (`backend/`) ke hosting serta menghubungkan aplikasi Flutter (`mobile/`).

---

## 1. Docker / VPS (Paling Praktis & Lengkap)

Cocok untuk VPS (Ubuntu/Debian), server lokal, atau platform container.

1. Salin `.env.example` menjadi `.env` dan ubah password database:
   ```bash
   cp .env.example .env
   ```
2. Jalankan API + MySQL:
   ```bash
   docker compose up -d --build
   ```
3. Uji API:
   ```text
   http://IP-SERVER:8080/index.php?r=ping
   ```
   Tabel dan data awal otomatis diimpor oleh `backend/docker/init_db.php` jika database masih kosong.
4. Untuk produksi di VPS, pasang reverse proxy (Nginx/Caddy/Cloudflare Tunnel) dengan HTTPS yang meneruskan domain (mis. `https://api.pesantrenanda.id`) ke `http://127.0.0.1:8080`, lalu isi `WAKAF_BASE_URL=https://api.pesantrenanda.id` di `.env`.

---

## 2. Railway (PHP Docker + Managed MySQL)

Konfigurasi sudah tersedia di `railway.json` dan `backend/Dockerfile`.

1. Push project ini ke repositori GitHub.
2. Di Railway: **New Project > Deploy from GitHub repo** dan pilih repo ini (Railway otomatis membaca `railway.json`).
3. Tambahkan service database: **+ New > Database > Add MySQL**.
4. Di service API PHP:
   - Buka **Variables** dan hubungkan variabel MySQL Railway (`MYSQLHOST`, `MYSQLPORT`, `MYSQLDATABASE`, `MYSQLUSER`, `MYSQLPASSWORD` — atau `MYSQL_URL`). `backend/api/config.php` sudah otomatis membaca variabel tersebut.
   - Tambahkan variabel:
     - `WAKAF_DEBUG=false`
     - `AUTO_MIGRATE=true`
     - `WAKAF_BASE_URL=https://<domain-railway-anda>` (isi setelah domain digenerate)
   - Buka **Volumes > Add Volume**, atur Mount Path ke `/var/www/html/uploads` agar foto program dan bukti transfer tidak hilang saat redeploy.
5. Buka **Settings > Networking > Generate Domain**, lalu uji:
   `https://<domain-railway-anda>/index.php?r=ping`

---

## 3. Render (Blueprint Docker + MySQL Eksternal)

Konfigurasi sudah tersedia di `render.yaml` dan `backend/Dockerfile`.

> Catatan: Render tidak menyediakan managed MySQL bawaan, jadi gunakan database MySQL eksternal gratis/terkelola (mis. Aiven for MySQL, TiDB Cloud, atau Remote MySQL cPanel/VPS).

1. Push project ini ke GitHub.
2. Di Render: **New > Blueprint** dan pilih repo ini (otomatis membaca `render.yaml`).
3. Isi variabel database (`WAKAF_DB_HOST`, `WAKAF_DB_PORT`, `WAKAF_DB_NAME`, `WAKAF_DB_USER`, `WAKAF_DB_PASS`) dan `WAKAF_BASE_URL` saat diminta Render.
4. Untuk produksi dengan unggahan gambar persisten, aktifkan bagian `disk:` di `render.yaml` (tersedia di paket berbayar Render) atau simpan gambar di layanan cloud/VPS.

---

## 4. cPanel / Shared Hosting

1. Jalankan skrip pengemasan di PowerShell (opsional, untuk membuat ZIP rapi):
   ```powershell
   .\backend\package-cpanel.ps1
   ```
   Hasilnya ada di `dist/wakaf-api-cpanel.zip`.
2. Di **cPanel > MySQL Databases**: buat database, buat user, dan berikan **All Privileges**.
3. Di **cPanel > phpMyAdmin**: pilih database tersebut > tab **Import** > unggah `backend/database/wakaf_pesantren.sql`.
   *(Jika phpMyAdmin menolak `CREATE DATABASE` di baris pertama, hapus 2 baris teratas `CREATE DATABASE...` dan `USE...` lalu impor ulang).*
4. Di **cPanel > File Manager**: unggah isi `backend/api/` ke `public_html/wakaf/api/` (atau subdomain `api.domainanda.id`). Pastikan file `.htaccess` ikut terunggah (aktifkan *Show Hidden Files*).
5. Edit `config.php` di server atau atur nilai `DB_HOST`, `DB_NAME`, `DB_USER`, `DB_PASS`, `BASE_URL`, dan ubah `DEBUG` menjadi `false`.
6. Pastikan folder `uploads/` memiliki izin `755` (atau `775`).
7. Uji di browser:
   `https://domainanda.id/wakaf/api/index.php?r=ping`

---

## 5. Hubungkan Aplikasi Flutter (`mobile/`)

Anda dapat langsung membangun APK dengan URL hosting tanpa mengubah kode secara manual melalui `--dart-define`:

```bash
cd mobile
flutter build apk --release --dart-define=API_BASE_URL=https://domainanda.id/wakaf/api/index.php
```

Atau ubah nilai `defaultValue` di `mobile/lib/config.dart`.

> **Penting setelah deploy:** Segera login sebagai admin (`admin@wakaf.id` / `admin123`) lalu ganti password di menu **Akun > Ganti Password**.
