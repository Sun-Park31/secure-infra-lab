-- 주의: CREATE TABLE IF NOT EXISTS 는 "이미 있으면" 구조 변경을 하지 않는다.
-- 개발 중 구조가 바뀌는 테이블은 CREATE OR REPLACE TABLE(MariaDB)로 재생성한다.
-- (users/login_attempts는 시드·상태 데이터라 재생성해도 안전, posts는 보존)

-- 사용자 (취약 모드: 평문 비밀번호 - 약한 로그인/인젝션 재현용)
CREATE OR REPLACE TABLE users (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  username   VARCHAR(50)  NOT NULL UNIQUE,
  password   VARCHAR(255) NOT NULL,
  role       VARCHAR(20)  NOT NULL DEFAULT 'user',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
INSERT INTO users (username, password, role) VALUES
  ('admin', 'admin123',  'admin'),
  ('alice', 'password1', 'user'),
  ('bob',   'qwerty',    'user');

-- 로그인 실패 추적 (안전 모드 계정 잠금용)
CREATE OR REPLACE TABLE login_attempts (
  username   VARCHAR(50) PRIMARY KEY,
  fail_count INT NOT NULL DEFAULT 0,
  last_fail  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 게시판 (사용자 작성 데이터라 보존)
CREATE TABLE IF NOT EXISTS posts (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  author     VARCHAR(50)  NOT NULL,
  title      VARCHAR(200) NOT NULL,
  body       TEXT         NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
