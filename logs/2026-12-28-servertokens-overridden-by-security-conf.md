# [2026-12-28] 서버 버전 숨김 설정이 Apache 기본 security.conf에 덮어써짐

## 1. 상황
- **주차/목표**: 3주차 - OWASP 점검에서 발견한 "서버 버전 노출(A02)"을 수정
- **작업**: Apache가 응답 헤더·에러 페이지에 `Apache/2.4.58 (Ubuntu)`를 노출하지 않도록 설정

## 2. AI에게 한 요청
- **사용한 AI**: Claude (Opus 4.8)
- **프롬프트(요지)**: 서버 버전 노출을 숨기는 수정을 target.sh에 반영해달라.

## 3. AI의 답과 틀린 지점
- **AI의 답**: `ServerTokens Prod` / `ServerSignature Off` 를 프로젝트 전용 설정 파일 `btq-env.conf`에 추가.
- **틀린 지점**: 데비안/우분투 Apache는 **기본 `security.conf`에 이미 `ServerTokens OS`가 설정**돼 있다. Apache는 `conf-enabled/*.conf`를 **알파벳 순으로** 읽고, `ServerTokens` 같은 전역 지시어는 **나중에 읽힌 값이 이긴다**. `btq-env.conf`(b)는 `security.conf`(s)보다 먼저 읽히므로, 뒤에 읽힌 `security.conf`의 `ServerTokens OS`가 AI가 넣은 `Prod`를 **덮어썼다**. 결과적으로 재배포해도 버전이 계속 노출됐다.

## 4. 틀린 것을 알아차린 방법
- 재배포 후 확인: `curl -sI http://localhost/ | grep -i server` → 여전히 `Server: Apache/2.4.58 (Ubuntu)` 노출.
- 설정은 넣었는데 적용이 안 됨 → 다른 설정이 덮어쓴다고 판단.

## 5. 원인 분석
- **분류**: AI의 설계 누락 (설정 우선순위·충돌 미고려)
- AI가 전역 지시어(`ServerTokens`)를 넣을 때 **"이 설정이 배포판 기본값으로 이미 어딘가에 설정돼 있는지"** 를 확인하지 않았다.
- 여러 파일로 쪼개진 Apache 설정의 **로드 순서(알파벳)와 나중 값 우선** 규칙을 고려하지 않았다.

## 6. 해결 과정
1. 재배포에도 버전이 노출됨을 확인 → 덮어쓰기 의심
2. 데비안 기본 `security.conf`에 `ServerTokens OS`가 있고, 이게 `btq-env.conf`보다 나중에 읽혀 이김을 확인
3. `btq-env.conf`에서 ServerTokens/ServerSignature 제거
4. **원래 설정 위치**인 `/etc/apache2/conf-available/security.conf`를 `sed`로 직접 변경:
   `ServerTokens Prod`, `ServerSignature Off`

## 7. 배운 점
- 전역 설정은 **"이미 어디서 설정되는지"** 를 먼저 확인하고, **그 위치에서** 바꾼다. 새 파일에 중복으로 넣으면 로드 순서에 따라 덮어써질 수 있다.
- 여러 conf로 쪼개진 설정은 **로드 순서(알파벳)로 나중 값이 이긴다**.
- "설정했는데 적용이 안 된다" 싶으면 `apachectl -S` 등으로 **실제 적용된 값**을 확인한다.
