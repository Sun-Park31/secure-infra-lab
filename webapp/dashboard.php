<?php
require __DIR__ . '/config/bootstrap.php';
if (empty($_SESSION['user'])) { header('Location: login.php'); exit; }
?>
<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><title>BTQ 대시보드</title>
<style>body{font-family:sans-serif;max-width:560px;margin:48px auto;line-height:1.7}
.flag{background:#111;color:#0f0;padding:10px;border-radius:6px;font-family:monospace}</style></head>
<body>
  <h1>환영합니다, <?= htmlspecialchars($_SESSION['user']) ?>님</h1>
  <p>권한: <?= htmlspecialchars($_SESSION['role'] ?? 'user') ?> · 모드: <?= VULN_MODE ? 'vuln' : 'safe' ?></p>
  <?php if (!empty($_SESSION['flag'])): ?>
    <p>공격 성공! 플래그를 획득했습니다:</p>
    <p class="flag"><?= htmlspecialchars($_SESSION['flag']) ?></p>
  <?php endif; ?>
  <p><a href="board.php">게시판으로</a> · <a href="logout.php">로그아웃</a></p>
</body></html>
