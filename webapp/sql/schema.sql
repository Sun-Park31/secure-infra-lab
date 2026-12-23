-- 최소 스키마 (설치 확인용). 실제 users/posts 설계는 웹앱 단계에서 확장.
CREATE TABLE IF NOT EXISTS users (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  username   VARCHAR(50)  NOT NULL UNIQUE,
  password   VARCHAR(255) NOT NULL,          -- 취약 모드: 평문(약한 로그인 재현용)
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 기본 계정 (약한 자격증명 - 공격 대상)
INSERT IGNORE INTO users (username, password) VALUES ('admin', 'admin123');
