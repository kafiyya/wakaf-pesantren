<?php
/**
 * REST API Aplikasi Wakaf Pesantren
 * Pemanggilan: index.php?r=nama/rute
 * Contoh: GET  index.php?r=programs
 *         POST index.php?r=auth/login
 */

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Auth-Token');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

require __DIR__ . '/config.php';
require __DIR__ . '/lib/core.php';

$routes = [];
require __DIR__ . '/lib/routes_public.php';
require __DIR__ . '/lib/routes_wakif.php';
require __DIR__ . '/lib/routes_admin.php';

$route = trim((string)($_GET['r'] ?? ''), '/');
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    if ($route === '' || $route === 'ping') {
        db();
        respond(['app' => 'Wakaf Pesantren API', 'version' => '1.0.0', 'time' => date('c')]);
    }
    $key = "$method $route";
    if (!isset($routes[$key])) fail("Rute '$route' ($method) tidak ditemukan.", 404);
    $routes[$key]();
} catch (ApiError $e) {
    http_response_code($e->status);
    echo json_encode(['success' => false, 'message' => $e->getMessage()], JSON_UNESCAPED_UNICODE);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'message' => DEBUG ? $e->getMessage() : 'Terjadi kesalahan database. Periksa konfigurasi config.php.',
    ], JSON_UNESCAPED_UNICODE);
} catch (Throwable $e) {
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'message' => DEBUG ? $e->getMessage() . ' @' . basename($e->getFile()) . ':' . $e->getLine() : 'Terjadi kesalahan server.',
    ], JSON_UNESCAPED_UNICODE);
}
