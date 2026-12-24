<?php
require __DIR__ . '/config/bootstrap.php';
if (empty($_SESSION['user'])) { header('Location: login.php'); exit; }

$msg = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $title = trim($_POST['title'] ?? '');
    $body  = $_POST['body'] ?? '';

    // 글 저장은 준비된 구문(안전)
    $pdo->prepare("INSERT INTO posts (author, title, body) VALUES (?, ?, ?)")
        ->execute([$_SESSION['user'], $title, $body]);

    // 파일 업로드
    if (!empty($_FILES['attach']['name'])) {
        $updir = __DIR__ . '/uploads';
        $name  = $_FILES['attach']['name'];
        $tmp   = $_FILES['attach']['tmp_name'];

        if (VULN_MODE) {
            // 취약: 검증 없이 원본 이름 그대로 저장 → .php 웹셸 업로드·실행 가능
            move_uploaded_file($tmp, "$updir/$name");
            app_log(['event' => 'FILE_UPLOAD', 'file' => $name, 'validated' => false]);
            $msg = "업로드됨: uploads/" . htmlspecialchars($name);
        } else {
            // 안전: 확장자 화이트리스트 + 파일명 무작위화
            $ext   = strtolower(pathinfo($name, PATHINFO_EXTENSION));
            $allow = ['jpg', 'jpeg', 'png', 'gif', 'pdf'];
            if (in_array($ext, $allow, true)) {
                $safe = bin2hex(random_bytes(8)) . "." . $ext;
                move_uploaded_file($tmp, "$updir/$safe");
                app_log(['event' => 'FILE_UPLOAD', 'file' => $safe, 'validated' => true]);
                $msg = "업로드됨: uploads/" . htmlspecialchars($safe);
            } else {
                app_log(['event' => 'FILE_UPLOAD_BLOCKED', 'file' => $name]);
                $msg = "허용되지 않는 파일 형식입니다: ." . htmlspecialchars($ext);
            }
        }
    }
}
?>
<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><title>글쓰기</title>
<style>body{font-family:sans-serif;max-width:560px;margin:40px auto}
input,textarea{display:block;width:100%;padding:8px;margin:6px 0;box-sizing:border-box}
.msg{color:#060}</style></head>
<body>
  <h1>글쓰기</h1>
  <?php if ($msg): ?><p class="msg"><?= $msg ?></p><?php endif; ?>
  <form method="post" enctype="multipart/form-data">
    <input name="title" placeholder="제목" required>
    <textarea name="body" rows="6" placeholder="본문"></textarea>
    <input type="file" name="attach">
    <button type="submit">등록</button>
  </form>
  <p><a href="board.php">목록</a></p>
</body></html>
