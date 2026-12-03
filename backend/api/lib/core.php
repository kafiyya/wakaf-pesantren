<?php
/** Fungsi inti: koneksi DB, respons JSON, input, autentikasi, unggahan. */

class ApiError extends Exception
{
    public int $status;
    public function __construct(string $message, int $status = 400)
    {
        parent::__construct($message);
        $this->status = $status;
    }
}

function db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $dsn = 'mysql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NAME . ';charset=utf8mb4';
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]);
        $pdo->exec("SET time_zone = '+07:00'");
    }
    return $pdo;
}

function q(string $sql, array $params = []): PDOStatement
{
    $st = db()->prepare($sql);
    $st->execute($params);
    return $st;
}

function rows(string $sql, array $params = []): array
{
    return q($sql, $params)->fetchAll();
}

function row(string $sql, array $params = []): ?array
{
    $r = q($sql, $params)->fetch();
    return $r === false ? null : $r;
}

function val(string $sql, array $params = [])
{
    $v = q($sql, $params)->fetchColumn();
    return $v === false ? null : $v;
}

function respond($data, int $status = 200): void
{
    http_response_code($status);
    echo json_encode(['success' => $status < 400, 'data' => $data], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function fail(string $message, int $status = 400): void
{
    throw new ApiError($message, $status);
}

/** Gabungan input JSON body dan form-data. */
function input(): array
{
    static $data = null;
    if ($data === null) {
        $data = $_POST;
        $raw = file_get_contents('php://input');
        if ($raw && stripos($_SERVER['CONTENT_TYPE'] ?? '', 'application/json') !== false) {
            $json = json_decode($raw, true);
            if (is_array($json)) {
                $data = array_merge($data, $json);
            }
        }
        $data = array_merge($_GET, $data);
    }
    return $data;
}

function in(string $key, $default = null)
{
    $d = input();
    if (!array_key_exists($key, $d)) return $default;
    $v = $d[$key];
    if (is_string($v)) $v = trim($v);
    return $v === '' ? $default : $v;
}

function required(array $keys): void
{
    foreach ($keys as $k) {
        if (in($k) === null) fail("Kolom '$k' wajib diisi.", 422);
    }
}

function base_url(): string
{
    if (BASE_URL !== '') return rtrim(BASE_URL, '/');
    $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off')
        || (($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https');
    $host = $_SERVER['HTTP_HOST'] ?? 'localhost';
    $dir = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'] ?? '/')), '/');
    return ($https ? 'https' : 'http') . '://' . $host . $dir;
}

function file_url(?string $path): ?string
{
    if (!$path) return null;
    if (preg_match('#^https?://#', $path)) return $path;
    return base_url() . '/' . ltrim($path, '/');
}

function bearer_token(): ?string
{
    $h = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    if (!$h && function_exists('getallheaders')) {
        foreach (getallheaders() as $k => $v) {
            if (strtolower($k) === 'authorization') $h = $v;
        }
    }
    if (preg_match('/Bearer\s+([a-f0-9]{64})/i', $h, $m)) return strtolower($m[1]);
    // Cadangan untuk hosting yang membuang header Authorization
    $x = $_SERVER['HTTP_X_AUTH_TOKEN'] ?? '';
    if (preg_match('/^[a-f0-9]{64}$/i', $x)) return strtolower($x);
    return null;
}

function current_user(): ?array
{
    static $user = false;
    if ($user === false) {
        $user = null;
        $token = bearer_token();
        if ($token) {
            $user = row(
                'SELECT u.id, u.nama, u.email, u.no_hp, u.alamat, u.role, u.created_at
                 FROM user_tokens t JOIN users u ON u.id = t.user_id
                 WHERE t.token = ? AND t.expires_at > NOW() AND u.aktif = 1',
                [$token]
            );
        }
    }
    return $user;
}

function require_user(): array
{
    $u = current_user();
    if (!$u) fail('Sesi berakhir. Silakan login kembali.', 401);
    return $u;
}

function require_admin(): array
{
    $u = require_user();
    if ($u['role'] !== 'admin') fail('Akses khusus admin.', 403);
    return $u;
}

/** Simpan file unggahan gambar, kembalikan path relatif atau null. */
function save_upload(string $field, string $folder): ?string
{
    if (empty($_FILES[$field]) || ($_FILES[$field]['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) {
        return null;
    }
    $f = $_FILES[$field];
    if ($f['error'] !== UPLOAD_ERR_OK) fail('Gagal mengunggah file (kode ' . $f['error'] . ').');
    if ($f['size'] > MAX_UPLOAD) fail('Ukuran file maksimal ' . round(MAX_UPLOAD / 1048576) . ' MB.');
    $info = @getimagesize($f['tmp_name']);
    $allowed = [IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png', IMAGETYPE_WEBP => 'webp'];
    if (!$info || !isset($allowed[$info[2]])) fail('File harus berupa gambar JPG, PNG, atau WEBP.');
    $dir = __DIR__ . '/../uploads/' . $folder;
    if (!is_dir($dir) && !mkdir($dir, 0755, true)) fail('Folder uploads tidak dapat ditulis.', 500);
    $name = date('Ymd') . '_' . bin2hex(random_bytes(8)) . '.' . $allowed[$info[2]];
    $ok = is_uploaded_file($f['tmp_name'])
        ? move_uploaded_file($f['tmp_name'], "$dir/$name")
        : rename($f['tmp_name'], "$dir/$name");
    if (!$ok) fail('Gagal menyimpan file.', 500);
    return "uploads/$folder/$name";
}

function delete_upload(?string $path): void
{
    if ($path && strpos($path, 'uploads/') === 0 && strpos($path, '..') === false) {
        $full = __DIR__ . '/../' . $path;
        if (is_file($full)) @unlink($full);
    }
}

function to_num($v): float
{
    if (is_int($v) || is_float($v)) return (float)$v;
    $v = trim((string)$v);
    // "150000" atau "150000.50" dibaca apa adanya; format "150.000" / "Rp 150.000" dibersihkan
    if (preg_match('/^\d+(\.\d{1,2})?$/', $v)) return (float)$v;
    $clean = preg_replace('/[^0-9]/', '', (string)$v);
    return $clean === '' ? 0.0 : (float)$clean;
}

function settings(): array
{
    $out = [];
    foreach (rows('SELECT k, v FROM settings') as $r) $out[$r['k']] = $r['v'];
    return $out;
}
