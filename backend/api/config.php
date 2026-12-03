<?php
/**
 * KONFIGURASI SERVER
 * Mendukung pengaturan lokal (XAMPP/cPanel) dan environment variable (Docker/Railway/Render).
 */

function env_first(array $keys, string $default = ''): string
{
    foreach ($keys as $key) {
        $val = getenv($key);
        if ($val !== false && $val !== '') {
            return $val;
        }
    }
    return $default;
}

$dbUrlRaw = env_first(['WAKAF_DB_URL', 'MYSQL_URL', 'DATABASE_URL']);
$parsedUrl = $dbUrlRaw !== '' ? @parse_url($dbUrlRaw) : false;
$dbUrl = is_array($parsedUrl) ? $parsedUrl : [];

define('DB_HOST', env_first(['WAKAF_DB_HOST', 'DB_HOST', 'MYSQLHOST'], $dbUrl['host'] ?? 'localhost'));
define('DB_PORT', env_first(['WAKAF_DB_PORT', 'DB_PORT', 'MYSQLPORT'], isset($dbUrl['port']) ? (string)$dbUrl['port'] : '3306'));
define('DB_NAME', env_first(['WAKAF_DB_NAME', 'DB_NAME', 'MYSQLDATABASE'], isset($dbUrl['path']) ? ltrim($dbUrl['path'], '/') : 'wakaf_pesantren'));
define('DB_USER', env_first(['WAKAF_DB_USER', 'DB_USER', 'MYSQLUSER'], isset($dbUrl['user']) ? urldecode($dbUrl['user']) : 'root'));

$envPass = getenv('WAKAF_DB_PASS');
if ($envPass === false) $envPass = getenv('DB_PASS');
if ($envPass === false) $envPass = getenv('MYSQLPASSWORD');
if ($envPass === false) $envPass = isset($dbUrl['pass']) ? urldecode($dbUrl['pass']) : '';
define('DB_PASS', $envPass);

define('BASE_URL', env_first(['WAKAF_BASE_URL', 'BASE_URL']));
define('TOKEN_DAYS', 30);
define('MAX_UPLOAD', 5 * 1024 * 1024);

date_default_timezone_set('Asia/Jakarta');

$envDebug = env_first(['WAKAF_DEBUG', 'APP_DEBUG']);
define('DEBUG', $envDebug !== '' ? filter_var($envDebug, FILTER_VALIDATE_BOOLEAN) : true);