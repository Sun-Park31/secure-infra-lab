<?php
require __DIR__ . '/config/bootstrap.php';
if (empty($_SESSION['user'])) { header('Location: login.php'); exit; }
$posts = $pdo->query("SELECT id, author, title, created_at FROM posts ORDER BY id DESC")->fetchAll();
?>
<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><title>BTQ 게시판</title>
<style>body{font-family:sans-serif;max-width:640px;margin:40px auto;line-height:1.7}
table{width:100%;border-collapse:collapse}td,th{border-bottom:1px solid #ddd;padding:6px;text-align:left}
.top{display:flex;justify-content:space-between;align-items:center}</style></head>
<body>
  <div class="top">
    <h1>게시판</h1>
    <span><?= htmlspecialchars($_SESSION['user']) ?> · <a href="write.php">글쓰기</a> · <a href="logout.php">로그아웃</a></span>
  </div>
  <table>
    <tr><th>#</th><th>제목</th><th>작성자</th><th>작성일</th></tr>
    <?php foreach ($posts as $p): ?>
      <tr>
        <td><?= (int)$p['id'] ?></td>
        <!-- 제목은 목록에서 항상 이스케이프 (XSS 지점은 본문 view.php) -->
        <td><a href="view.php?id=<?= (int)$p['id'] ?>"><?= htmlspecialchars($p['title']) ?></a></td>
        <td><?= htmlspecialchars($p['author']) ?></td>
        <td><?= htmlspecialchars($p['created_at']) ?></td>
      </tr>
    <?php endforeach; ?>
  </table>
  <p style="color:#888"><a href="uploads/">첨부파일 보관함</a></p>
</body></html>
