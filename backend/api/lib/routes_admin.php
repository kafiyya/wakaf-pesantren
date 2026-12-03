<?php
/** Endpoint khusus admin / nazhir. */

$routes['GET admin/dashboard'] = function () {
    require_admin();
    $total = row("SELECT COALESCE(SUM(total_transfer),0) AS total, COUNT(*) AS n,
        COUNT(DISTINCT COALESCE(CAST(user_id AS CHAR), email, nama_wakif)) AS wakif
        FROM donations WHERE status = 'terverifikasi'");
    $bulanIni = (float)val("SELECT COALESCE(SUM(total_transfer),0) FROM donations
        WHERE status = 'terverifikasi' AND DATE_FORMAT(COALESCE(verified_at, created_at), '%Y-%m') = DATE_FORMAT(NOW(), '%Y-%m')");
    $counts = [];
    foreach (rows('SELECT status, COUNT(*) AS n FROM donations GROUP BY status') as $r) $counts[$r['status']] = (int)$r['n'];

    // Penerimaan 6 bulan terakhir
    $monthly = [];
    for ($i = 5; $i >= 0; $i--) $monthly[date('Y-m', strtotime("first day of -$i month"))] = 0.0;
    foreach (rows("SELECT DATE_FORMAT(COALESCE(verified_at, created_at), '%Y-%m') AS ym, SUM(total_transfer) AS total
        FROM donations WHERE status = 'terverifikasi'
        AND COALESCE(verified_at, created_at) >= DATE_SUB(DATE_FORMAT(NOW(), '%Y-%m-01'), INTERVAL 5 MONTH)
        GROUP BY ym") as $r) {
        if (isset($monthly[$r['ym']])) $monthly[$r['ym']] = (float)$r['total'];
    }

    respond([
        'total_terkumpul' => (float)$total['total'],
        'transaksi_terverifikasi' => (int)$total['n'],
        'jumlah_wakif' => (int)$total['wakif'],
        'bulan_ini' => $bulanIni,
        'menunggu_verifikasi' => $counts['menunggu_verifikasi'] ?? 0,
        'menunggu_pembayaran' => $counts['menunggu_pembayaran'] ?? 0,
        'ditolak' => $counts['ditolak'] ?? 0,
        'program_aktif' => (int)val("SELECT COUNT(*) FROM programs WHERE status = 'aktif'"),
        'total_disalurkan' => (float)val('SELECT COALESCE(SUM(dana_disalurkan),0) FROM program_updates'),
        'nilai_aset' => (float)val('SELECT COALESCE(SUM(nilai_perolehan),0) FROM assets'),
        'jumlah_aset' => (int)val('SELECT COUNT(*) FROM assets'),
        'pengguna' => (int)val("SELECT COUNT(*) FROM users WHERE role = 'wakif'"),
        'bulanan' => array_map(fn($k, $v) => ['bulan' => $k, 'total' => $v], array_keys($monthly), array_values($monthly)),
        'program_teratas' => array_map('fmt_program', rows(PROGRAM_SELECT . " WHERE p.status = 'aktif' ORDER BY terkumpul DESC LIMIT 5")),
    ]);
};

// ---------- Transaksi ----------

$routes['GET admin/donations'] = function () {
    require_admin();
    $where = [];
    $params = [];
    if (in('status') && in('status') !== 'semua') {
        $where[] = 'd.status = ?';
        $params[] = in('status');
    }
    if (in('program_id')) {
        $where[] = 'd.program_id = ?';
        $params[] = (int)in('program_id');
    }
    if (in('q')) {
        $where[] = '(d.kode LIKE ? OR d.nama_wakif LIKE ? OR d.no_hp LIKE ? OR d.email LIKE ?)';
        for ($i = 0; $i < 4; $i++) $params[] = '%' . in('q') . '%';
    }
    $limit = min(500, max(1, (int)in('limit', 200)));
    $sql = DONATION_SELECT . ($where ? ' WHERE ' . implode(' AND ', $where) : '') . " ORDER BY d.id DESC LIMIT $limit";
    respond(array_map('fmt_donation', rows($sql, $params)));
};

$routes['POST admin/donations/verify'] = function () {
    $admin = require_admin();
    required(['id', 'status']);
    $status = in('status');
    if (!in_array($status, ['terverifikasi', 'ditolak', 'menunggu_verifikasi'], true)) fail('Status tidak valid.', 422);
    if ($status === 'ditolak' && !in('catatan')) fail('Isi alasan penolakan agar wakif mengetahuinya.', 422);
    $d = row('SELECT * FROM donations WHERE id = ?', [(int)in('id')]);
    if (!$d) fail('Transaksi tidak ditemukan.', 404);
    $total = in('total_transfer') !== null ? to_num(in('total_transfer')) : (float)$d['total_transfer'];
    q('UPDATE donations SET status = ?, catatan_admin = ?, total_transfer = ?, verified_by = ?, verified_at = ? WHERE id = ?', [
        $status, in('catatan'), $total,
        $status === 'menunggu_verifikasi' ? null : $admin['id'],
        $status === 'menunggu_verifikasi' ? null : date('Y-m-d H:i:s'),
        $d['id'],
    ]);
    respond(fmt_donation(row(DONATION_SELECT . ' WHERE d.id = ?', [$d['id']])));
};

// Catat wakaf tunai/langsung di kantor (langsung terverifikasi)
$routes['POST admin/donations/manual'] = function () {
    $admin = require_admin();
    required(['program_id', 'nama_wakif', 'nominal']);
    if (!val('SELECT id FROM programs WHERE id = ?', [(int)in('program_id')])) fail('Program tidak ditemukan.', 404);
    $nominal = to_num(in('nominal'));
    if ($nominal <= 0) fail('Nominal tidak valid.', 422);
    $kode = new_donation_code();
    $bukti = save_upload('bukti', 'bukti');
    q("INSERT INTO donations (kode, program_id, nama_wakif, email, no_hp, atas_nama, doa, anonim, nominal, kode_unik,
        total_transfer, bank_account_id, bukti_transfer, status, catatan_admin, verified_by, verified_at)
        VALUES (?,?,?,?,?,?,?,?,?,0,?,?,?,'terverifikasi',?,?,NOW())", [
        $kode, (int)in('program_id'), in('nama_wakif'), in('email'), in('no_hp'), in('atas_nama'), in('doa'),
        filter_var(in('anonim', false), FILTER_VALIDATE_BOOLEAN) ? 1 : 0,
        $nominal, $nominal, in('bank_account_id') ? (int)in('bank_account_id') : null, $bukti,
        in('catatan', 'Dicatat manual oleh admin'), $admin['id'],
    ]);
    respond(fmt_donation(find_donation_by_code($kode)), 201);
};

$routes['POST admin/donations/delete'] = function () {
    require_admin();
    required(['id']);
    $d = row('SELECT * FROM donations WHERE id = ?', [(int)in('id')]);
    if (!$d) fail('Transaksi tidak ditemukan.', 404);
    if ($d['status'] === 'terverifikasi') fail('Transaksi terverifikasi tidak dapat dihapus. Ubah status terlebih dahulu bila memang keliru.', 422);
    delete_upload($d['bukti_transfer']);
    q('DELETE FROM donations WHERE id = ?', [$d['id']]);
    respond(true);
};

// ---------- Program ----------

$routes['POST admin/programs/save'] = function () {
    require_admin();
    required(['judul']);
    $id = in('id') ? (int)in('id') : null;
    $old = $id ? row('SELECT * FROM programs WHERE id = ?', [$id]) : null;
    if ($id && !$old) fail('Program tidak ditemukan.', 404);
    $status = in('status', 'aktif');
    if (!in_array($status, ['draft', 'aktif', 'selesai'], true)) fail('Status tidak valid.', 422);
    $gambar = save_upload('gambar', 'program');
    $data = [
        in('category_id') ? (int)in('category_id') : null, in('judul'), in('ringkasan'), in('deskripsi'),
        to_num(in('target_dana', 0)), in('lokasi'), in('tanggal_mulai'), in('tanggal_selesai'), $status,
        filter_var(in('unggulan', false), FILTER_VALIDATE_BOOLEAN) ? 1 : 0,
    ];
    if ($old) {
        if ($gambar) delete_upload($old['gambar']);
        $data[] = $gambar ?: $old['gambar'];
        $data[] = $id;
        q('UPDATE programs SET category_id=?, judul=?, ringkasan=?, deskripsi=?, target_dana=?, lokasi=?, tanggal_mulai=?,
            tanggal_selesai=?, status=?, unggulan=?, gambar=?, updated_at=NOW() WHERE id=?', $data);
    } else {
        $data[] = $gambar;
        q('INSERT INTO programs (category_id, judul, ringkasan, deskripsi, target_dana, lokasi, tanggal_mulai, tanggal_selesai,
            status, unggulan, gambar) VALUES (?,?,?,?,?,?,?,?,?,?,?)', $data);
        $id = (int)db()->lastInsertId();
    }
    respond(fmt_program(row(PROGRAM_SELECT . ' WHERE p.id = ?', [$id])));
};

$routes['POST admin/programs/delete'] = function () {
    require_admin();
    required(['id']);
    $p = row('SELECT * FROM programs WHERE id = ?', [(int)in('id')]);
    if (!$p) fail('Program tidak ditemukan.', 404);
    if (val('SELECT COUNT(*) FROM donations WHERE program_id = ?', [$p['id']]) > 0) {
        fail('Program sudah memiliki transaksi wakaf. Ubah status menjadi "selesai" agar riwayat tetap tersimpan.', 422);
    }
    delete_upload($p['gambar']);
    q('DELETE FROM programs WHERE id = ?', [$p['id']]);
    respond(true);
};

// ---------- Kabar / laporan penyaluran ----------

$routes['POST admin/updates/save'] = function () {
    require_admin();
    required(['program_id', 'judul']);
    $id = in('id') ? (int)in('id') : null;
    $old = $id ? row('SELECT * FROM program_updates WHERE id = ?', [$id]) : null;
    $gambar = save_upload('gambar', 'kabar');
    $data = [(int)in('program_id'), in('judul'), in('isi'), to_num(in('dana_disalurkan', 0)), in('tanggal', date('Y-m-d'))];
    if ($old) {
        if ($gambar) delete_upload($old['gambar']);
        $data[] = $gambar ?: $old['gambar'];
        $data[] = $id;
        q('UPDATE program_updates SET program_id=?, judul=?, isi=?, dana_disalurkan=?, tanggal=?, gambar=? WHERE id=?', $data);
    } else {
        $data[] = $gambar;
        q('INSERT INTO program_updates (program_id, judul, isi, dana_disalurkan, tanggal, gambar) VALUES (?,?,?,?,?,?)', $data);
    }
    respond(true);
};

$routes['POST admin/updates/delete'] = function () {
    require_admin();
    required(['id']);
    $u = row('SELECT * FROM program_updates WHERE id = ?', [(int)in('id')]);
    if ($u) {
        delete_upload($u['gambar']);
        q('DELETE FROM program_updates WHERE id = ?', [$u['id']]);
    }
    respond(true);
};

// ---------- Aset wakaf ----------

$routes['POST admin/assets/save'] = function () {
    require_admin();
    required(['nama_aset']);
    $id = in('id') ? (int)in('id') : null;
    $old = $id ? row('SELECT * FROM assets WHERE id = ?', [$id]) : null;
    $jenis = in('jenis', 'lainnya');
    $status = in('status', 'digunakan');
    if (!in_array($jenis, ['tanah', 'bangunan', 'kendaraan', 'peralatan', 'uang', 'lainnya'], true)) fail('Jenis aset tidak valid.', 422);
    if (!in_array($status, ['dalam_proses', 'digunakan', 'produktif', 'lainnya'], true)) fail('Status aset tidak valid.', 422);
    $foto = save_upload('foto', 'aset');
    $data = [
        in('nama_aset'), $jenis, in('luas'), in('lokasi'), to_num(in('nilai_perolehan', 0)), in('tanggal_perolehan'),
        in('wakif'), in('program_id') ? (int)in('program_id') : null, in('no_aiw'), in('no_sertifikat'), $status, in('pemanfaatan'),
    ];
    if ($old) {
        if ($foto) delete_upload($old['foto']);
        $data[] = $foto ?: $old['foto'];
        $data[] = $id;
        q('UPDATE assets SET nama_aset=?, jenis=?, luas=?, lokasi=?, nilai_perolehan=?, tanggal_perolehan=?, wakif=?, program_id=?,
            no_aiw=?, no_sertifikat=?, status=?, pemanfaatan=?, foto=? WHERE id=?', $data);
    } else {
        $data[] = $foto;
        q('INSERT INTO assets (nama_aset, jenis, luas, lokasi, nilai_perolehan, tanggal_perolehan, wakif, program_id, no_aiw,
            no_sertifikat, status, pemanfaatan, foto) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)', $data);
    }
    respond(true);
};

$routes['POST admin/assets/delete'] = function () {
    require_admin();
    required(['id']);
    $a = row('SELECT * FROM assets WHERE id = ?', [(int)in('id')]);
    if ($a) {
        delete_upload($a['foto']);
        q('DELETE FROM assets WHERE id = ?', [$a['id']]);
    }
    respond(true);
};

// ---------- Rekening, kategori, pengaturan ----------

$routes['GET admin/banks'] = function () {
    require_admin();
    respond(array_map('fmt_bank', rows('SELECT * FROM bank_accounts ORDER BY id')));
};

$routes['POST admin/banks/save'] = function () {
    require_admin();
    required(['nama_bank', 'no_rekening', 'atas_nama']);
    $aktif = filter_var(in('aktif', true), FILTER_VALIDATE_BOOLEAN) ? 1 : 0;
    if (in('id')) {
        q('UPDATE bank_accounts SET nama_bank=?, no_rekening=?, atas_nama=?, aktif=? WHERE id=?',
            [in('nama_bank'), in('no_rekening'), in('atas_nama'), $aktif, (int)in('id')]);
    } else {
        q('INSERT INTO bank_accounts (nama_bank, no_rekening, atas_nama, aktif) VALUES (?,?,?,?)',
            [in('nama_bank'), in('no_rekening'), in('atas_nama'), $aktif]);
    }
    respond(true);
};

$routes['POST admin/banks/delete'] = function () {
    require_admin();
    required(['id']);
    // Rekening yang sudah dipakai transaksi cukup dinonaktifkan
    if (val('SELECT COUNT(*) FROM donations WHERE bank_account_id = ?', [(int)in('id')]) > 0) {
        q('UPDATE bank_accounts SET aktif = 0 WHERE id = ?', [(int)in('id')]);
    } else {
        q('DELETE FROM bank_accounts WHERE id = ?', [(int)in('id')]);
    }
    respond(true);
};

$routes['POST admin/categories/save'] = function () {
    require_admin();
    required(['nama']);
    if (in('id')) {
        q('UPDATE categories SET nama=?, ikon=?, urutan=? WHERE id=?', [in('nama'), in('ikon'), (int)in('urutan', 0), (int)in('id')]);
    } else {
        q('INSERT INTO categories (nama, ikon, urutan) VALUES (?,?,?)', [in('nama'), in('ikon'), (int)in('urutan', 0)]);
    }
    respond(true);
};

$routes['POST admin/categories/delete'] = function () {
    require_admin();
    required(['id']);
    q('DELETE FROM categories WHERE id = ?', [(int)in('id')]);
    respond(true);
};

$routes['POST admin/settings/save'] = function () {
    require_admin();
    $keys = ['nama_lembaga', 'nama_nazhir', 'alamat', 'telepon', 'whatsapp', 'email', 'no_bwi', 'tentang', 'minimal_wakaf', 'kode_unik'];
    $d = input();
    foreach ($keys as $k) {
        if (array_key_exists($k, $d)) {
            q('INSERT INTO settings (k, v) VALUES (?, ?) ON DUPLICATE KEY UPDATE v = VALUES(v)', [$k, trim((string)$d[$k])]);
        }
    }
    respond(settings());
};

// ---------- Pengguna ----------

$routes['GET admin/users'] = function () {
    require_admin();
    $params = [];
    $sql = "SELECT u.id, u.nama, u.email, u.no_hp, u.alamat, u.role, u.aktif, u.created_at,
        COALESCE((SELECT SUM(total_transfer) FROM donations d WHERE d.user_id = u.id AND d.status = 'terverifikasi'), 0) AS total_wakaf
        FROM users u";
    if (in('q')) {
        $sql .= ' WHERE u.nama LIKE ? OR u.email LIKE ? OR u.no_hp LIKE ?';
        $params = array_fill(0, 3, '%' . in('q') . '%');
    }
    $sql .= ' ORDER BY u.id DESC LIMIT 500';
    respond(array_map(function ($u) {
        $u['id'] = (int)$u['id'];
        $u['aktif'] = (int)$u['aktif'] === 1;
        $u['total_wakaf'] = (float)$u['total_wakaf'];
        return $u;
    }, rows($sql, $params)));
};

$routes['POST admin/users/save'] = function () {
    $admin = require_admin();
    required(['id']);
    $id = (int)in('id');
    if ($id === (int)$admin['id']) fail('Tidak dapat mengubah peran atau status akun Anda sendiri.', 422);
    $role = in('role', 'wakif');
    if (!in_array($role, ['wakif', 'admin'], true)) fail('Peran tidak valid.', 422);
    $aktif = filter_var(in('aktif', true), FILTER_VALIDATE_BOOLEAN) ? 1 : 0;
    q('UPDATE users SET role = ?, aktif = ? WHERE id = ?', [$role, $aktif, $id]);
    if (!$aktif) q('DELETE FROM user_tokens WHERE user_id = ?', [$id]);
    if (in('password_baru')) {
        if (strlen(in('password_baru')) < 6) fail('Password minimal 6 karakter.', 422);
        q('UPDATE users SET password_hash = ? WHERE id = ?', [password_hash(in('password_baru'), PASSWORD_BCRYPT), $id]);
    }
    respond(true);
};

// ---------- Laporan ----------

$routes['GET admin/report'] = function () {
    require_admin();
    $from = in('from', date('Y-m-01'));
    $to = in('to', date('Y-m-d'));
    if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $from) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $to)) fail('Format tanggal harus YYYY-MM-DD.', 422);
    $where = "d.status = 'terverifikasi' AND DATE(COALESCE(d.verified_at, d.created_at)) BETWEEN ? AND ?";
    $params = [$from, $to];
    if (in('program_id')) {
        $where .= ' AND d.program_id = ?';
        $params[] = (int)in('program_id');
    }
    $items = array_map('fmt_donation', rows(DONATION_SELECT . " WHERE $where ORDER BY COALESCE(d.verified_at, d.created_at)", $params));
    $perProgram = rows("SELECT p.judul AS program, COUNT(*) AS transaksi, SUM(d.total_transfer) AS total
        FROM donations d JOIN programs p ON p.id = d.program_id WHERE $where GROUP BY p.id, p.judul ORDER BY total DESC", $params);
    $disalurkan = rows('SELECT u.tanggal, u.judul, u.dana_disalurkan, p.judul AS program FROM program_updates u
        JOIN programs p ON p.id = u.program_id WHERE u.tanggal BETWEEN ? AND ? AND u.dana_disalurkan > 0 ORDER BY u.tanggal', [$from, $to]);
    $sum = 0;
    foreach ($items as $i) $sum += $i['total_transfer'];
    $sumOut = 0;
    foreach ($disalurkan as &$x) {
        $x['dana_disalurkan'] = (float)$x['dana_disalurkan'];
        $sumOut += $x['dana_disalurkan'];
    }
    unset($x);
    respond([
        'dari' => $from,
        'sampai' => $to,
        'total_penerimaan' => $sum,
        'jumlah_transaksi' => count($items),
        'total_penyaluran' => $sumOut,
        'per_program' => array_map(fn($r) => ['program' => $r['program'], 'transaksi' => (int)$r['transaksi'], 'total' => (float)$r['total']], $perProgram),
        'penyaluran' => $disalurkan,
        'items' => $items,
    ]);
};
