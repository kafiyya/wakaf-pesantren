<?php
/**
 * Inisialisasi skema & data awal secara idempoten saat container start.
 * Aman untuk managed MySQL (Railway/Aiven/TiDB/cPanel) tanpa hak CREATE DATABASE.
 */

require '/var/www/html/config.php';

if (DB_HOST === '' || DB_NAME === '' || DB_USER === '') {
    fwrite(STDERR, "[init_db] Konfigurasi DB belum lengkap, lewati migrasi otomatis.\n");
    exit(0);
}

$pdo = null;
$dsn = 'mysql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NAME . ';charset=utf8mb4';
for ($i = 1; $i <= 5; $i++) {
    try {
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]);
        break;
    } catch (Throwable $e) {
        if ($i === 5) {
            fwrite(STDERR, "[init_db] Gagal konek DB: " . $e->getMessage() . "\n");
            exit(1);
        }
        sleep(2);
    }
}

$exists = $pdo->query("SHOW TABLES LIKE 'settings'")->fetchColumn();
if ($exists !== false) {
    exit(0);
}

$sqlPath = '/var/www/database/wakaf_pesantren.sql';
if (!is_file($sqlPath)) {
    fwrite(STDERR, "[init_db] File SQL tidak ditemukan: $sqlPath\n");
    exit(1);
}

$raw = file_get_contents($sqlPath);
// Hilangkan CREATE DATABASE / USE agar kompatibel dengan nama DB dari penyedia hosting.
$raw = preg_replace('/^\s*(CREATE\s+DATABASE|USE)\b[^;]*;/im', '', $raw);

foreach (split_sql_statements($raw) as $stmt) {
    $pdo->exec($stmt);
}

fwrite(STDOUT, "[init_db] Skema dan data awal berhasil diimpor ke database '" . DB_NAME . "'.\n");

/** Pecah skrip SQL menjadi statement tunggal dengan menghormati string literal & komentar. */
function split_sql_statements(string $sql): array
{
    $statements = [];
    $buf = '';
    $len = strlen($sql);
    $inSingle = false;
    $inDouble = false;

    for ($i = 0; $i < $len; $i++) {
        $ch = $sql[$i];
        $next = $i + 1 < $len ? $sql[$i + 1] : '';

        if (!$inSingle && !$inDouble) {
            if ($ch === '-' && $next === '-') {
                while ($i < $len && $sql[$i] !== "\n") $i++;
                continue;
            }
            if ($ch === '/' && $next === '*') {
                $i += 2;
                while ($i + 1 < $len && !($sql[$i] === '*' && $sql[$i + 1] === '/')) $i++;
                $i++;
                continue;
            }
        }

        if ($ch === '\\' && ($inSingle || $inDouble) && $i + 1 < $len) {
            $buf .= $ch . $sql[++$i];
            continue;
        }
        if ($ch === "'" && !$inDouble) $inSingle = !$inSingle;
        elseif ($ch === '"' && !$inSingle) $inDouble = !$inDouble;

        if ($ch === ';' && !$inSingle && !$inDouble) {
            $trimmed = trim($buf);
            if ($trimmed !== '') $statements[] = $trimmed;
            $buf = '';
        } else {
            $buf .= $ch;
        }
    }

    $trimmed = trim($buf);
    if ($trimmed !== '') $statements[] = $trimmed;
    return $statements;
}
