<?php
/** Endpoint transaksi wakaf (wakif terdaftar maupun tamu). */

const DONATION_SELECT = "SELECT d.*, p.judul AS program, c.nama AS kategori,
    b.nama_bank, b.no_rekening, b.atas_nama AS rekening_atas_nama, v.nama AS diverifikasi_oleh
    FROM donations d
    JOIN programs p ON p.id = d.program_id
    LEFT JOIN categories c ON c.id = p.category_id
    LEFT JOIN bank_accounts b ON b.id = d.bank_account_id
    LEFT JOIN users v ON v.id = d.verified_by";

function fmt_donation(array $d): array
{
    foreach (['id', 'program_id', 'kode_unik'] as $k) $d[$k] = (int)$d[$k];
    foreach (['user_id', 'bank_account_id', 'verified_by'] as $k) $d[$k] = $d[$k] !== null ? (int)$d[$k] : null;
    $d['nominal'] = (float)$d['nominal'];
    $d['total_transfer'] = (float)$d['total_transfer'];
    $d['anonim'] = (int)$d['anonim'] === 1;
    $d['bukti_transfer'] = file_url($d['bukti_transfer']);
    return $d;
}

function new_donation_code(): string
{
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    do {
        $rand = '';
        for ($i = 0; $i < 5; $i++) $rand .= $chars[random_int(0, strlen($chars) - 1)];
        $kode = 'WKF' . date('ymd') . $rand;
    } while (val('SELECT id FROM donations WHERE kode = ?', [$kode]));
    return $kode;
}

function find_donation_by_code(string $kode): array
{
    $d = row(DONATION_SELECT . ' WHERE d.kode = ?', [strtoupper($kode)]);
    if (!$d) fail('Transaksi tidak ditemukan.', 404);
    return $d;
}

$routes['POST donations/create'] = function () {
    $user = current_user();
    required(['program_id', 'nominal']);
    $program = row('SELECT * FROM programs WHERE id = ?', [(int)in('program_id')]);
    if (!$program) fail('Program tidak ditemukan.', 404);
    if ($program['status'] !== 'aktif') fail('Program ini sudah tidak menerima wakaf.', 422);

    $s = settings();
    $nominal = to_num(in('nominal'));
    $minimal = (float)($s['minimal_wakaf'] ?? 10000);
    if ($nominal < $minimal) fail('Nominal wakaf minimal Rp ' . number_format($minimal, 0, ',', '.') . '.', 422);
    if ($nominal > 10000000000) fail('Nominal terlalu besar. Hubungi pengelola untuk wakaf dalam jumlah besar.', 422);

    $nama = in('nama_wakif', $user['nama'] ?? null);
    if (!$nama) fail('Nama wakif wajib diisi.', 422);

    $bankId = in('bank_account_id') ? (int)in('bank_account_id') : null;
    if ($bankId && !val('SELECT id FROM bank_accounts WHERE id = ? AND aktif = 1', [$bankId])) fail('Rekening tidak valid.', 422);

    $kodeUnik = (($s['kode_unik'] ?? '1') === '1') ? random_int(1, 499) : 0;
    $kode = new_donation_code();
    q('INSERT INTO donations (kode, user_id, program_id, nama_wakif, email, no_hp, atas_nama, doa, anonim,
        nominal, kode_unik, total_transfer, bank_account_id, status)
        VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)', [
        $kode, $user['id'] ?? null, (int)$program['id'], $nama,
        in('email', $user['email'] ?? null), in('no_hp', $user['no_hp'] ?? null),
        in('atas_nama'), in('doa'), filter_var(in('anonim', false), FILTER_VALIDATE_BOOLEAN) ? 1 : 0,
        $nominal, $kodeUnik, $nominal + $kodeUnik, $bankId, 'menunggu_pembayaran',
    ]);
    respond(fmt_donation(find_donation_by_code($kode)), 201);
};

// Unggah bukti transfer (multipart: kode, bukti)
$routes['POST donations/upload'] = function () {
    required(['kode']);
    $d = find_donation_by_code(in('kode'));
    if ($d['status'] === 'terverifikasi') fail('Transaksi ini sudah terverifikasi.', 422);
    $path = save_upload('bukti', 'bukti');
    if (!$path) fail('Pilih foto bukti transfer terlebih dahulu.', 422);
    delete_upload($d['bukti_transfer']);
    q("UPDATE donations SET bukti_transfer = ?, status = 'menunggu_verifikasi', catatan_admin = NULL WHERE id = ?", [$path, $d['id']]);
    respond(fmt_donation(find_donation_by_code($d['kode'])));
};

// Cek status transaksi berdasarkan kode (untuk wakif tamu)
$routes['GET donation'] = function () {
    required(['kode']);
    $d = fmt_donation(find_donation_by_code(in('kode')));
    $u = current_user();
    $isOwner = $u && ($u['role'] === 'admin' || $u['id'] === $d['user_id']);
    if (!$isOwner) {
        // Data kontak tidak ditampilkan kepada pihak lain
        $d['email'] = null;
        $d['no_hp'] = null;
    }
    respond($d);
};

$routes['GET donations/mine'] = function () {
    $u = require_user();
    $list = array_map('fmt_donation', rows(DONATION_SELECT . ' WHERE d.user_id = ? ORDER BY d.id DESC', [$u['id']]));
    $total = 0;
    foreach ($list as $d) if ($d['status'] === 'terverifikasi') $total += $d['total_transfer'];
    respond(['total_wakaf' => $total, 'items' => $list]);
};

// Pengguna yang login dapat mengklaim transaksi tamu berdasarkan kode
$routes['POST donations/claim'] = function () {
    $u = require_user();
    required(['kode']);
    $d = find_donation_by_code(in('kode'));
    if ($d['user_id'] && (int)$d['user_id'] !== (int)$u['id']) fail('Transaksi milik akun lain.', 403);
    q('UPDATE donations SET user_id = ? WHERE id = ?', [$u['id'], $d['id']]);
    respond(true);
};
