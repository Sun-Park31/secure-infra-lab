# OWASP Top 10 (2025) 점검표 — 공격 대상 웹앱

> 기준: **OWASP Top 10:2025** (2025-11 공개, 2026-01 최종). 취약 모드 기준으로 10개 항목을 해당/비해당 점검.
> 상세 취약점·수정은 [VULNERABILITIES.md](./VULNERABILITIES.md) 참고.

| # | 카테고리 | 해당 여부 | 근거 / 비고 |
|---|---|---|---|
| A01 | Broken Access Control | △ 부분 | CSRF 토큰 없음(글쓰기·로그인 폼). 접근 제어 자체는 로그인 요구로 기본 수준 |
| A02 | Security Misconfiguration | ✅ 해당 | 디렉터리 노출(`+Indexes`), 서버 버전 노출, 응답 charset 미지정(**수정함**) |
| A03 | Software Supply Chain Failures | ✖ 비해당 | 외부 라이브러리 의존 거의 없음(순수 PHP + OS 기본 패키지). 공급망 요소 미미 |
| A04 | Cryptographic Failures | ✅ 해당 | 비밀번호 **평문 저장**(users 테이블), 전송 구간 **HTTP**(HTTPS 미적용) |
| A05 | Injection | ✅ 해당 | SQL 인젝션(로그인), 저장형 XSS(게시판 본문) |
| A06 | Insecure Design | ✅ 해당 | 파일 업로드 검증 부재 → 웹셸 업로드·실행(RCE) |
| A07 | Authentication Failures | ✅ 해당 | 무차별 대입 제한 없음, 약한 비밀번호(admin123) |
| A08 | Software or Data Integrity Failures | ✖ 비해당 | 역직렬화·업데이트 무결성 관련 기능 없음 |
| A09 | Security Logging and Alerting Failures | △ 부분 | 앱 이벤트 JSON 로깅은 구현(양호 방향). 단, 실시간 알림·모니터링은 없음(5주차 SIEM에서 보완 예정) |
| A10 | Mishandling of Exceptional Conditions | △ 부분 | DB 연결 실패 시 예외 메시지를 화면에 노출(정보 노출 소지). 그 외 예외 처리는 기본 수준 |

## 점검 요약
- **명확히 해당 (의도한 취약점)**: A02, A05, A06, A07 — 의도적으로 심은 5개 취약점이 여기에 매핑됨.
- **점검 중 추가로 드러난 것**: A04(평문 비밀번호·HTTP), A01(CSRF 없음), A02(서버 버전 노출) — 의도하지 않았으나 점검에서 식별.
- **비해당**: A03, A08 — 해당 기능/요소가 없음.

## 조치
| 항목 | 조치 |
|---|---|
| A02 charset 미지정 | **수정 완료** (`AddDefaultCharset UTF-8`) |
| A02 서버 버전 노출 | **수정** (`ServerTokens Prod`, `ServerSignature Off`) |
| A01 CSRF 없음 | 미수정 — 학습 범위(의도한 5개 취약점) 밖. 추후 CSRF 토큰 도입 과제로 기록 |
| A04 평문 비밀번호·HTTP | 미수정 — 취약 모드 실습 특성(약한 로그인·인젝션 재현)상 평문 유지. 운영 시 해시(`password_hash`)·HTTPS 필요 |
