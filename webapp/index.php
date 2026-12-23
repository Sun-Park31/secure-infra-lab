<?php
// 설치 확인용 페이지. 로그인·게시판은 다음 단계에서 교체됨.
$mode = $_SERVER['VULN_MODE'] ?? getenv('VULN_MODE') ?: 'unknown';

$cfg = require '/etc/btq/config.php';
$db_status = '연결 안 됨';
try {
    $pdo = new PDO(
        "mysql:host={$cfg['db_host']};dbname={$cfg['db_name']};charset=utf8mb4",
        $cfg['db_user'], $cfg['db_pass'],
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
    );
    $c = $pdo->query("SELECT COUNT(*) AS c FROM users")->fetch(PDO::FETCH_ASSOC);
    $db_status = "연결 성공 (users 행 수: {$c['c']})";
} catch (Throwable $e) {
    $db_status = '연결 실패: ' . $e->getMessage();
}
?>
<!DOCTYPE html>
<html lang="ko">
<head><meta charset="utf-8"><title>BTQ 공격 대상 - 설치 확인</title></head>
<body style="font-family:sans-serif;max-width:640px;margin:48px auto;line-height:1.7">
  <h1>Blue Team Quest · 공격 대상 웹앱</h1>
  <ul>
    <li>PHP 버전: <?= htmlspecialchars(phpversion()) ?></li>
    <li>VULN_MODE: <strong><?= htmlspecialchars($mode) ?></strong></li>
    <li>DB 상태: <?= htmlspecialchars($db_status) ?></li>
  </ul>
  <p style="color:#888">설치 확인용 페이지입니다. 로그인·게시판은 다음 단계에서 추가됩니다.</p>
</body>
</html>
