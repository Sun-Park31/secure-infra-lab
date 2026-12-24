<?php
declare(strict_types=1);
session_start();

// VULN_MODE: Apache SetEnv로 주입된 값 (on=취약, off=안전)
$mode = $_SERVER['VULN_MODE'] ?? getenv('VULN_MODE') ?: 'off';
define('VULN_MODE', $mode === 'on');

// 플래그 (전역)
$GLOBALS['FLAGS'] = require __DIR__ . '/flags.php';

// DB 접속 (자격증명은 웹 루트 밖 /etc/btq/config.php 에서)
$cfg = require '/etc/btq/config.php';
try {
    $pdo = new PDO(
        "mysql:host={$cfg['db_host']};dbname={$cfg['db_name']};charset=utf8mb4",
        $cfg['db_user'], $cfg['db_pass'],
        [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]
    );
} catch (Throwable $e) {
    http_response_code(500);
    exit('DB 연결 실패: ' . htmlspecialchars($e->getMessage()));
}

require_once __DIR__ . '/../lib/logger.php';
require_once __DIR__ . '/../lib/auth.php';

// 로그인한 사용자에게 '세션 비밀' 쿠키 발급 (저장형 XSS 쿠키 탈취 실습용)
// 취약 모드: HttpOnly 없음 -> JS(document.cookie)로 읽힘
// 안전 모드: HttpOnly  -> JS로 못 읽음
if (!empty($_SESSION['user'])) {
    setcookie('btq_secret', $GLOBALS['FLAGS']['stored_xss'], [
        'path'     => '/',
        'httponly' => !VULN_MODE,
    ]);
}
