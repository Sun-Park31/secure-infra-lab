<?php
require __DIR__ . '/config/bootstrap.php';

$error = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $u = $_POST['username'] ?? '';
    $p = $_POST['password'] ?? '';

    if (VULN_MODE) {
        // ===== 취약 모드 =====
        // 취약점 A) SQL 인젝션: 입력을 쿼리에 그대로 연결
        // 취약점 B) 약한 로그인: 실패 횟수 제한(계정 잠금) 없음 → 무차별 대입 무제한
        $sql = "SELECT * FROM users WHERE username = '$u' AND password = '$p'";
        $row = $pdo->query($sql)->fetch();

        if ($row) {
            $_SESSION['user'] = $row['username'];
            $_SESSION['role'] = $row['role'];

            // 올바른 비밀번호 없이 통과했다면 = 인젝션으로 뚫은 것
            if ($row['password'] !== $p) {
                $_SESSION['flag'] = $GLOBALS['FLAGS']['sql_injection'];
                app_log(['event' => 'LOGIN_SUCCESS', 'username' => $u, 'via' => 'sql_injection']);
            } else {
                // 정상 자격증명 (admin은 약한 비밀번호라 무차별 대입 대상)
                $_SESSION['flag'] = ($row['username'] === 'admin')
                    ? $GLOBALS['FLAGS']['weak_login'] : null;
                app_log(['event' => 'LOGIN_SUCCESS', 'username' => $u, 'via' => 'password']);
            }
            header('Location: dashboard.php');
            exit;
        }
        app_log(['event' => 'LOGIN_FAIL', 'username' => $u]);
        $error = '아이디 또는 비밀번호가 올바르지 않습니다.';

    } else {
        // ===== 안전 모드 =====
        if (is_locked($pdo, $u)) {
            app_log(['event' => 'LOGIN_LOCKED', 'username' => $u]);
            $error = '로그인 시도가 많아 계정이 잠겼습니다. 잠시 후 다시 시도하세요.';
        } else {
            // 방어 A) 준비된 구문(prepared statement)으로 인젝션 차단
            $stmt = $pdo->prepare("SELECT * FROM users WHERE username = ? AND password = ?");
            $stmt->execute([$u, $p]);
            $row = $stmt->fetch();

            if ($row) {
                reset_fail($pdo, $u);
                $_SESSION['user'] = $row['username'];
                $_SESSION['role'] = $row['role'];
                $_SESSION['flag'] = null;   // 안전 모드에선 플래그를 내주지 않음
                app_log(['event' => 'LOGIN_SUCCESS', 'username' => $u, 'via' => 'password']);
                header('Location: dashboard.php');
                exit;
            }
            // 방어 B) 실패 기록 → 임계치 초과 시 계정 잠금(무차별 대입 방어)
            record_fail($pdo, $u);
            app_log(['event' => 'LOGIN_FAIL', 'username' => $u]);
            $error = '아이디 또는 비밀번호가 올바르지 않습니다.';
        }
    }
}
?>
<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><title>BTQ 로그인</title>
<style>body{font-family:sans-serif;max-width:360px;margin:60px auto}
input{display:block;width:100%;padding:8px;margin:6px 0;box-sizing:border-box}
button{padding:8px 16px}.err{color:#c00}.mode{color:#888;font-size:.85rem}</style></head>
<body>
  <h1>로그인</h1>
  <p class="mode">현재 모드: <strong><?= VULN_MODE ? '취약(vuln)' : '안전(safe)' ?></strong></p>
  <?php if ($error): ?><p class="err"><?= htmlspecialchars($error) ?></p><?php endif; ?>
  <form method="post">
    <input name="username" placeholder="아이디" autofocus>
    <input name="password" type="password" placeholder="비밀번호">
    <button type="submit">로그인</button>
  </form>
</body></html>
