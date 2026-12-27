# 공격 대상 웹앱 — 취약점 목록

> 학습용으로 **의도적으로** 취약점을 넣은 웹앱이다. `VULN_MODE` 환경변수로
> 취약 모드(on)와 안전 모드(off)를 전환하며, 같은 공격이 어떻게 막히는지와
> 로그 차이를 비교한다. 취약점마다 공격 성공 시 `FLAG{...}`를 획득한다.
>
> OWASP 매핑은 **OWASP Top 10 2025** 기준이다 (2025-11 공개, 2026-01 최종 — 현 최신판).
> 참고: 2025판에서 Injection은 A03→A05, Security Misconfiguration은 A05→A02로 번호가 바뀌었고,
> A03 Software Supply Chain Failures와 A10 Mishandling of Exceptional Conditions가 신규 추가됨.

## 환경
- 스택: Ubuntu 24.04 + Apache + PHP + MariaDB (LAMP)
- 모드 전환: `settings.yml`의 `vuln_mode` → `vagrant provision target`
- 자동 공격: `attacks/attack.sh http://<target-ip>` (Kali에서 실행)
- 로그: 앱 이벤트 `/var/log/btq/app.log`(JSON) · 웹 요청 `/var/log/apache2/access.log`

---

## 의도한 취약점 5개

### 1. 약한 로그인 (무차별 대입 무제한)
- **OWASP**: A07:2025 Authentication Failures
- **위치**: `login.php` — 취약 모드 분기 (로그인 실패 횟수 제한 없음)
- **공격**: admin에 비밀번호 사전을 무제한 시도 → `admin123` 획득
- **남는 로그**: `app.log` `LOGIN_FAIL` 다수 / `access.log` `POST /login.php` 반복
- **플래그**: `FLAG{w3ak_login_no_lockout}`
- **고치는 법(안전 모드)**: 5분 내 5회 실패 시 **계정 잠금**(`login_attempts` 테이블). 추가로 강한 비밀번호 정책 필요 — 잠금만으로는 약한 비번이 빨리 뚫리면 임계치 전에 통과됨.

### 2. SQL 인젝션 (인증 우회)
- **OWASP**: A05:2025 Injection
- **위치**: `login.php` — 취약 모드에서 입력을 쿼리에 문자열 연결
  `"SELECT * FROM users WHERE username = '$u' AND password = '$p'"`
- **공격**: 아이디에 `admin' -- ` → 비밀번호 검사 구문이 주석 처리되어 우회
- **남는 로그**: `app.log` `LOGIN_SUCCESS via sql_injection`, username 필드에 인젝션 문자열 (페이로드가 POST 본문이라 access.log에는 경로만)
- **플래그**: `FLAG{sqli_auth_bypass}`
- **고치는 법(안전 모드)**: **준비된 구문(prepared statement)** 으로 입력과 쿼리 구조 분리.

### 3. 저장형 XSS (쿠키 탈취)
- **OWASP**: A05:2025 Injection (XSS)
- **위치**: `view.php` — 취약 모드에서 글 본문을 이스케이프 없이 출력
- **공격**: 글 본문에 `<script>alert(document.cookie)</script>` 저장 → 열람 시 실행 → HttpOnly 없는 `btq_secret` 쿠키 탈취
- **남는 로그**: 앱 로그 없음 / `access.log` `POST /write.php`, `GET /view.php?id=` (페이로드는 DB에 저장되어 로그엔 흔적이 적음 — 탐지 어려운 공격)
- **플래그**: `FLAG{stored_xss_cookie}`
- **고치는 법(안전 모드)**: 출력 시 `htmlspecialchars()` 이스케이프 + 세션 쿠키 **HttpOnly** 설정(JS가 못 읽게). 이중 방어.

### 4. 파일 업로드 (웹셸 → 원격 코드 실행)
- **OWASP**: A06:2025 Insecure Design (CWE-434 Unrestricted File Upload)
- **위치**: `write.php` — 취약 모드에서 확장자 검증 없이 원본 이름으로 저장
- **공격**: `shell.php`(`<?php system($_GET['c']); ?>`) 업로드 → `uploads/shell.php?c=cat /opt/btq/flag_upload.txt` 로 서버 명령 실행(RCE)
- **남는 로그**: `app.log` `FILE_UPLOAD` / `access.log`에 `GET /uploads/shell.php?c=cat ...` — **웹셸 명령이 쿼리스트링에 그대로** 남음(대표적 탐지 포인트)
- **플래그**: `FLAG{webshell_upload}`
- **고치는 법(안전 모드)**: 확장자 **화이트리스트**(jpg/png/gif/pdf) + 파일명 무작위화 + uploads 디렉터리에서 **PHP 실행 차단**(`php_admin_flag engine off`).

### 5. 디렉터리 노출 (Directory Listing)
- **OWASP**: A02:2025 Security Misconfiguration
- **위치**: Apache 설정 `btq-uploads.conf` — 취약 모드에서 `Options +Indexes`
- **공격**: `uploads/` 접속 → 파일 목록 노출 → `secret_memo.txt` 열람
- **남는 로그**: `access.log` `GET /uploads/`, `GET /uploads/secret_memo.txt`
- **플래그**: `FLAG{dir_listing_exposed}`
- **고치는 법(안전 모드)**: `Options -Indexes`(목록 숨김 → 403).

---

## 점검 중 발견한 추가 이슈 (의도하지 않음)

> AI가 생성한 코드에 **의도치 않게** 포함되었거나 기본 설정에서 비롯된 것. 3주차 점검에서 식별.

| 이슈 | OWASP | 상태 | 조치 |
|---|---|---|---|
| 응답 charset 미지정(.txt) — 인코딩 추측에 의한 XSS 벡터 가능 | A02:2025 Security Misconfiguration | **수정함** | `AddDefaultCharset UTF-8` 추가 |
| 서버 버전 노출 (`Apache/2.4.58 (Ubuntu)` 에러 페이지) | A02:2025 Security Misconfiguration | 미수정 | `ServerTokens Prod` / `ServerSignature Off` 로 숨김 가능 |
| CSRF 토큰 없음 (글쓰기·로그인 폼) | A01:2025 Broken Access Control | 미수정(설계 범위 밖) | 폼에 CSRF 토큰 도입 검토 |

---

## AI 버그/실수 기록 (logs/)

프로젝트 진행 중 AI(Claude)가 만든 **버그·설계 실수**는 별도 문제 해결 로그로 기록.

| 날짜 | 내용 |
|---|---|
| 2026-12-24 | `CREATE TABLE IF NOT EXISTS`가 스키마 변경을 반영하지 못함 → `CREATE OR REPLACE TABLE` |
| 2026-12-27 | 자동 공격 스크립트에서 무차별 대입이 admin을 잠가 이후 단계 실패 → 세션용 공격은 다른 계정 사용 |
