<?php
// 계정 잠금 (안전 모드 무차별 대입 방어): 5분 내 5회 실패 시 잠금
const LOCK_THRESHOLD = 5;
const LOCK_WINDOW    = 300; // 초

function is_locked(PDO $pdo, string $username): bool {
    $stmt = $pdo->prepare("SELECT fail_count, last_fail FROM login_attempts WHERE username = ?");
    $stmt->execute([$username]);
    $row = $stmt->fetch();
    if (!$row) return false;
    $within = (time() - strtotime($row['last_fail'])) < LOCK_WINDOW;
    return $row['fail_count'] >= LOCK_THRESHOLD && $within;
}

function record_fail(PDO $pdo, string $username): void {
    $pdo->prepare(
        "INSERT INTO login_attempts (username, fail_count, last_fail)
         VALUES (?, 1, NOW())
         ON DUPLICATE KEY UPDATE fail_count = fail_count + 1, last_fail = NOW()"
    )->execute([$username]);
}

function reset_fail(PDO $pdo, string $username): void {
    $pdo->prepare("DELETE FROM login_attempts WHERE username = ?")->execute([$username]);
}
