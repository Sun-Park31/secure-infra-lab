<?php
require __DIR__ . '/config/bootstrap.php';
if (empty($_SESSION['user'])) { header('Location: login.php'); exit; }

$id = (int)($_GET['id'] ?? 0);
$stmt = $pdo->prepare("SELECT * FROM posts WHERE id = ?");   // 글 조회는 준비된 구문(안전)
$stmt->execute([$id]);
$post = $stmt->fetch();
if (!$post) { http_response_code(404); exit('글을 찾을 수 없습니다.'); }
?>
<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><title><?= htmlspecialchars($post['title']) ?></title>
<style>body{font-family:sans-serif;max-width:640px;margin:40px auto;line-height:1.7}
.body{border:1px solid #ddd;border-radius:6px;padding:16px;margin:12px 0}</style></head>
<body>
  <h1><?= htmlspecialchars($post['title']) ?></h1>
  <p>작성자: <?= htmlspecialchars($post['author']) ?> · <?= htmlspecialchars($post['created_at']) ?></p>
  <div class="body">
<?php if (VULN_MODE): ?>
    <?= $post['body'] /* 취약: 이스케이프 없이 그대로 출력 → 저장형 XSS */ ?>
<?php else: ?>
    <?= nl2br(htmlspecialchars($post['body'])) /* 안전: HTML 이스케이프 */ ?>
<?php endif; ?>
  </div>
  <p><a href="board.php">목록</a></p>
</body></html>
