<?php
/** Endpoint publik dan akun pengguna. */

const PROGRAM_SELECT = "SELECT p.*, c.nama AS kategori, c.ikon AS kategori_ikon,
    COALESCE((SELECT SUM(d.total_transfer) FROM donations d WHERE d.program_id = p.id AND d.status = 'terverifikasi'), 0) AS terkumpul,
    (SELECT COUNT(*) FROM donations d WHERE d.program_id = p.id AND d.status = 'terverifikasi') AS jumlah_wakif,
    COALESCE((SELECT SUM(u.dana_disalurkan) FROM program_updates u WHERE u.program_id = p.id), 0) AS disalurkan
    FROM programs p LEFT JOIN categories c ON c.id = p.category_id";

function fmt_program(array $p): array
{
    $p['id'] = (int)$p['id'];
    $p['category_id'] = $p['category_id'] !== null ? (int)$p['category_id'] : null;
    $p['target_dana'] = (float)$p['target_dana'];
    $p['terkumpul'] = (float)$p['terkumpul'];
    $p['disalurkan'] = (float)$p['disalurkan'];
    $p['jumlah_wakif'] = (int)$p['jumlah_wakif'];
    $p['unggulan'] = (int)$p['unggulan'] === 1;
    $p['gambar'] = file_url($p['gambar']);
    $p['persen'] = $p['target_dana'] > 0 ? round(min(100, $p['terkumpul'] / $p['target_dana'] * 100), 1) : 0;
    $p['sisa_hari'] = null;
    if ($p['tanggal_selesai']) {
        $diff = (strtotime($p['tanggal_selesai']) - strtotime(date('Y-m-d'))) / 86400;
        $p['sisa_hari'] = max(0, (int)$diff);
    }
    return $p;
}

function fmt_bank(array $b): array
{
    $b['id'] = (int)$b['id'];
    $b['aktif'] = (int)$b['aktif'] === 1;
    return $b;
}

function public_name(array $d): string
{
    return (int)$d['anonim'] === 1 ? 'Hamba Allah' : $d['nama_wakif'];
}

function issue_token(int $userId): string
{
    $token = bin2hex(random_bytes(32));
    q('INSERT INTO user_tokens (user_id, token, expires_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL ' . (int)TOKEN_DAYS . ' DAY))', [$userId, $token]);
    q('DELETE FROM user_tokens WHERE expires_at < NOW()');
    return $token;
}

function user_public(int $id): array
{
    $u = row('SELECT id, nama, email, no_hp, alamat, role, created_at FROM users WHERE id = ?', [$id]);
    $u['id'] = (int)$u['id'];
    return $u;
}

$routes['GET info'] = function () {
    $s = settings();
    $stats = row("SELECT COALESCE(SUM(total_transfer),0) AS total, COUNT(*) AS transaksi,
        COUNT(DISTINCT COALESCE(CAST(user_id AS CHAR), email, nama_wakif)) AS wakif
        FROM donations WHERE status = 'terverifikasi'");
    respond([
        'settings' => $s,
        'banks' => array_map('fmt_bank', rows('SELECT * FROM bank_accounts WHERE aktif = 1 ORDER BY id')),
        'categories' => array_map(function ($c) {
            $c['id'] = (int)$c['id'];
            return $c;
        }, rows('SELECT * FROM categories ORDER BY urutan, id')),
        'stats' => [
            'total_terkumpul' => (float)$stats['total'],
            'jumlah_transaksi' => (int)$stats['transaksi'],
            'jumlah_wakif' => (int)$stats['wakif'],
            'program_aktif' => (int)val("SELECT COUNT(*) FROM programs WHERE status = 'aktif'"),
            'total_disalurkan' => (float)val('SELECT COALESCE(SUM(dana_disalurkan),0) FROM program_updates'),
            'jumlah_aset' => (int)val('SELECT COUNT(*) FROM assets'),
        ],
    ]);
};

$routes['GET programs'] = function () {
    $where = [];
    $params = [];
    $status = in('status', 'aktif');
    if ($status !== 'semua') {
        $where[] = 'p.status = ?';
        $params[] = $status;
    }
    if (in('category_id')) {
        $where[] = 'p.category_id = ?';
        $params[] = (int)in('category_id');
    }
    if (in('q')) {
        $where[] = '(p.judul LIKE ? OR p.ringkasan LIKE ?)';
        $params[] = '%' . in('q') . '%';
        $params[] = '%' . in('q') . '%';
    }
    if (in('unggulan')) $where[] = 'p.unggulan = 1';
    $sql = PROGRAM_SELECT . ($where ? ' WHERE ' . implode(' AND ', $where) : '') . ' ORDER BY p.unggulan DESC, p.id DESC';
    respond(array_map('fmt_program', rows($sql, $params)));
};

$routes['GET program'] = function () {
    required(['id']);
    $p = row(PROGRAM_SELECT . ' WHERE p.id = ?', [(int)in('id')]);
    if (!$p) fail('Program tidak ditemukan.', 404);
    $p = fmt_program($p);
    $p['updates'] = array_map(function ($u) {
        $u['id'] = (int)$u['id'];
        $u['dana_disalurkan'] = (float)$u['dana_disalurkan'];
        $u['gambar'] = file_url($u['gambar']);
        return $u;
    }, rows('SELECT * FROM program_updates WHERE program_id = ? ORDER BY tanggal DESC, id DESC', [$p['id']]));
    $p['wakif_terbaru'] = array_map(function ($d) {
        return [
            'nama' => public_name($d),
            'nominal' => (float)$d['total_transfer'],
            'doa' => $d['doa'],
            'waktu' => $d['verified_at'] ?: $d['created_at'],
        ];
    }, rows("SELECT * FROM donations WHERE program_id = ? AND status = 'terverifikasi' ORDER BY verified_at DESC, id DESC LIMIT 30", [$p['id']]));
    respond($p);
};

$routes['GET assets'] = function () {
    respond(array_map('fmt_asset', rows('SELECT a.*, p.judul AS program FROM assets a LEFT JOIN programs p ON p.id = a.program_id ORDER BY a.id DESC')));
};

function fmt_asset(array $a): array
{
    $a['id'] = (int)$a['id'];
    $a['program_id'] = $a['program_id'] !== null ? (int)$a['program_id'] : null;
    $a['nilai_perolehan'] = (float)$a['nilai_perolehan'];
    $a['foto'] = file_url($a['foto']);
    return $a;
}

// ---------- Autentikasi ----------

$routes['POST auth/register'] = function () {
    required(['nama', 'email', 'password']);
    $email = strtolower(in('email'));
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) fail('Format email tidak valid.', 422);
    if (strlen(in('password')) < 6) fail('Password minimal 6 karakter.', 422);
    if (val('SELECT id FROM users WHERE email = ?', [$email])) fail('Email sudah terdaftar. Silakan login.', 409);
    q('INSERT INTO users (nama, email, no_hp, alamat, password_hash, role) VALUES (?, ?, ?, ?, ?, ?)', [
        in('nama'), $email, in('no_hp'), in('alamat'), password_hash(in('password'), PASSWORD_BCRYPT), 'wakif',
    ]);
    $id = (int)db()->lastInsertId();
    respond(['token' => issue_token($id), 'user' => user_public($id)], 201);
};

$routes['POST auth/login'] = function () {
    required(['email', 'password']);
    $u = row('SELECT * FROM users WHERE email = ?', [strtolower(in('email'))]);
    if (!$u || !password_verify(in('password'), $u['password_hash'])) fail('Email atau password salah.', 401);
    if ((int)$u['aktif'] !== 1) fail('Akun dinonaktifkan. Hubungi pengelola.', 403);
    respond(['token' => issue_token((int)$u['id']), 'user' => user_public((int)$u['id'])]);
};

$routes['POST auth/logout'] = function () {
    $t = bearer_token();
    if ($t) q('DELETE FROM user_tokens WHERE token = ?', [$t]);
    respond(true);
};

$routes['GET auth/me'] = function () {
    $u = require_user();
    respond(user_public((int)$u['id']));
};

$routes['POST auth/profile'] = function () {
    $u = require_user();
    required(['nama']);
    q('UPDATE users SET nama = ?, no_hp = ?, alamat = ? WHERE id = ?', [in('nama'), in('no_hp'), in('alamat'), $u['id']]);
    respond(user_public((int)$u['id']));
};

$routes['POST auth/password'] = function () {
    $u = require_user();
    required(['password_lama', 'password_baru']);
    $hash = val('SELECT password_hash FROM users WHERE id = ?', [$u['id']]);
    if (!password_verify(in('password_lama'), $hash)) fail('Password lama salah.', 422);
    if (strlen(in('password_baru')) < 6) fail('Password baru minimal 6 karakter.', 422);
    q('UPDATE users SET password_hash = ? WHERE id = ?', [password_hash(in('password_baru'), PASSWORD_BCRYPT), $u['id']]);
    respond(true);
};
