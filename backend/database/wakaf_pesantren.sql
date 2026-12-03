CREATE DATABASE IF NOT EXISTS wakaf_pesantren CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE wakaf_pesantren;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS user_tokens;
DROP TABLE IF EXISTS program_updates;
DROP TABLE IF EXISTS donations;
DROP TABLE IF EXISTS assets;
DROP TABLE IF EXISTS programs;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS bank_accounts;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS settings;

SET FOREIGN_KEY_CHECKS = 1;

-- Pengaturan umum lembaga (key-value)
CREATE TABLE settings (
  k VARCHAR(64) NOT NULL PRIMARY KEY,
  v TEXT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Pengguna: wakif (donatur) dan admin (nazhir/pengelola)
CREATE TABLE users (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nama VARCHAR(120) NOT NULL,
  email VARCHAR(160) NOT NULL,
  no_hp VARCHAR(30) NULL,
  alamat VARCHAR(255) NULL,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('wakif','admin') NOT NULL DEFAULT 'wakif',
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Token sesi login (Bearer token)
CREATE TABLE user_tokens (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  token CHAR(64) NOT NULL,
  expires_at DATETIME NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_token (token),
  KEY idx_tokens_user (user_id),
  CONSTRAINT fk_tokens_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Kategori wakaf
CREATE TABLE categories (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nama VARCHAR(80) NOT NULL,
  ikon VARCHAR(40) NULL,
  urutan INT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Program / proyek wakaf
CREATE TABLE programs (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  category_id INT UNSIGNED NULL,
  judul VARCHAR(200) NOT NULL,
  ringkasan VARCHAR(300) NULL,
  deskripsi TEXT NULL,
  target_dana DECIMAL(15,2) NOT NULL DEFAULT 0,
  gambar VARCHAR(255) NULL,
  lokasi VARCHAR(200) NULL,
  tanggal_mulai DATE NULL,
  tanggal_selesai DATE NULL,
  status ENUM('draft','aktif','selesai') NOT NULL DEFAULT 'aktif',
  unggulan TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL,
  KEY idx_programs_status (status),
  CONSTRAINT fk_programs_cat FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Rekening penerimaan wakaf
CREATE TABLE bank_accounts (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nama_bank VARCHAR(80) NOT NULL,
  no_rekening VARCHAR(50) NOT NULL,
  atas_nama VARCHAR(120) NOT NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Transaksi wakaf
CREATE TABLE donations (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  kode VARCHAR(40) NOT NULL,
  user_id INT UNSIGNED NULL,
  program_id INT UNSIGNED NOT NULL,
  nama_wakif VARCHAR(120) NOT NULL,
  email VARCHAR(160) NULL,
  no_hp VARCHAR(30) NULL,
  atas_nama VARCHAR(160) NULL COMMENT 'Wakaf diniatkan atas nama (mis. orang tua/almarhum)',
  doa TEXT NULL,
  anonim TINYINT(1) NOT NULL DEFAULT 0,
  nominal DECIMAL(15,2) NOT NULL,
  kode_unik INT NOT NULL DEFAULT 0,
  total_transfer DECIMAL(15,2) NOT NULL,
  bank_account_id INT UNSIGNED NULL,
  bukti_transfer VARCHAR(255) NULL,
  status ENUM('menunggu_pembayaran','menunggu_verifikasi','terverifikasi','ditolak') NOT NULL DEFAULT 'menunggu_pembayaran',
  catatan_admin VARCHAR(255) NULL,
  verified_by INT UNSIGNED NULL,
  verified_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_donations_kode (kode),
  KEY idx_donations_status (status),
  KEY idx_donations_program (program_id),
  KEY idx_donations_user (user_id),
  CONSTRAINT fk_don_program FOREIGN KEY (program_id) REFERENCES programs(id) ON DELETE RESTRICT,
  CONSTRAINT fk_don_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT fk_don_bank FOREIGN KEY (bank_account_id) REFERENCES bank_accounts(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Kabar terbaru / laporan penyaluran per program
CREATE TABLE program_updates (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  program_id INT UNSIGNED NOT NULL,
  judul VARCHAR(200) NOT NULL,
  isi TEXT NULL,
  gambar VARCHAR(255) NULL,
  dana_disalurkan DECIMAL(15,2) NOT NULL DEFAULT 0,
  tanggal DATE NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_updates_program (program_id),
  CONSTRAINT fk_updates_program FOREIGN KEY (program_id) REFERENCES programs(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Inventaris aset wakaf yang dikelola nazhir
CREATE TABLE assets (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nama_aset VARCHAR(200) NOT NULL,
  jenis ENUM('tanah','bangunan','kendaraan','peralatan','uang','lainnya') NOT NULL DEFAULT 'lainnya',
  luas VARCHAR(60) NULL,
  lokasi VARCHAR(255) NULL,
  nilai_perolehan DECIMAL(15,2) NOT NULL DEFAULT 0,
  tanggal_perolehan DATE NULL,
  wakif VARCHAR(160) NULL,
  program_id INT UNSIGNED NULL,
  no_aiw VARCHAR(80) NULL COMMENT 'Nomor Akta Ikrar Wakaf',
  no_sertifikat VARCHAR(80) NULL,
  status ENUM('dalam_proses','digunakan','produktif','lainnya') NOT NULL DEFAULT 'digunakan',
  pemanfaatan TEXT NULL,
  foto VARCHAR(255) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_assets_program FOREIGN KEY (program_id) REFERENCES programs(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================================
-- DATA AWAL
-- =============================================================

INSERT INTO settings (k, v) VALUES
('nama_lembaga', 'Pondok Pesantren Al-Hikmah'),
('nama_nazhir', 'Nazhir Wakaf Pondok Pesantren Al-Hikmah'),
('alamat', 'Jl. Contoh No. 1, Kota Anda'),
('telepon', '081234567890'),
('whatsapp', '6281234567890'),
('email', 'wakaf@pesantren.id'),
('no_bwi', ''),
('tentang', 'Lembaga pengelola wakaf pondok pesantren untuk pembangunan sarana pendidikan, wakaf produktif, dan kemaslahatan umat.'),
('minimal_wakaf', '10000'),
('kode_unik', '1');

-- Akun admin awal -> Email: admin@wakaf.id | Password: admin123
INSERT INTO users (nama, email, no_hp, password_hash, role) VALUES
('Administrator', 'admin@wakaf.id', '081234567890', '$2y$10$i1.xsXLsNjYjGv0xfE1q1O3XZRjNIoTEgyfeDxPVEy47SLn/GHxcC', 'admin');

INSERT INTO categories (nama, ikon, urutan) VALUES
('Wakaf Uang', 'payments', 1),
('Wakaf Bangunan', 'apartment', 2),
('Wakaf Tanah', 'landscape', 3),
('Wakaf Al-Qur\'an', 'menu_book', 4),
('Wakaf Sumur & Air', 'water_drop', 5),
('Wakaf Produktif', 'storefront', 6);

INSERT INTO bank_accounts (nama_bank, no_rekening, atas_nama, aktif) VALUES
('Bank Syariah Indonesia (BSI)', '7000000001', 'Yayasan Pesantren Al-Hikmah', 1),
('Bank Muamalat', '1230000001', 'Yayasan Pesantren Al-Hikmah', 1);

INSERT INTO programs (category_id, judul, ringkasan, deskripsi, target_dana, lokasi, tanggal_mulai, tanggal_selesai, status, unggulan) VALUES
(2, 'Pembangunan Asrama Santri Putra', 'Asrama 3 lantai untuk 300 santri penghafal Al-Qur\'an.', 'Jumlah santri terus bertambah sementara kapasitas asrama terbatas. Wakaf Anda digunakan untuk pembangunan asrama 3 lantai berkapasitas 300 santri, lengkap dengan kamar mandi dan ruang belajar.', 1500000000, 'Kompleks Pesantren Blok A', CURDATE(), DATE_ADD(CURDATE(), INTERVAL 365 DAY), 'aktif', 1),
(4, 'Wakaf 1.000 Mushaf Al-Qur\'an', 'Mushaf untuk santri dan masjid binaan pesantren.', 'Pengadaan 1.000 mushaf Al-Qur\'an standar Kemenag untuk santri baru dan masjid binaan di pelosok desa.', 100000000, 'Pesantren dan masjid binaan', CURDATE(), DATE_ADD(CURDATE(), INTERVAL 120 DAY), 'aktif', 0),
(5, 'Sumur Bor Air Bersih', 'Sumber air bersih untuk santri dan warga sekitar.', 'Pembuatan sumur bor dalam beserta tandon dan instalasi untuk memenuhi kebutuhan air wudhu dan sehari-hari santri serta warga sekitar pesantren.', 75000000, 'Area belakang masjid pesantren', CURDATE(), NULL, 'aktif', 0),
(6, 'Wakaf Produktif Kebun Kurma & Toko Pesantren', 'Hasil usaha untuk beasiswa santri yatim dan dhuafa.', 'Dana wakaf dikelola sebagai aset produktif (kebun dan toko pesantren). Pokok wakaf tetap terjaga, sedangkan hasilnya disalurkan untuk beasiswa santri yatim dan dhuafa.', 500000000, 'Lahan wakaf pesantren', CURDATE(), NULL, 'aktif', 1);