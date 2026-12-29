# 눈빛(Nunbit) — 직접 만드는 SIEM 설계서

> Blue Team Quest 4주차 산출물 · 5~8주차 구현 대상
> 2~3주차에 만든 취약 웹앱이 남기는 로그를 수집·분석해 공격을 탐지하는 경량 SIEM

---

## 1. 개요

| 항목 | 내용 |
|---|---|
| 이름 | **눈빛 (Nunbit)** — "지켜본다"는 뜻, SOC의 감시 역할에서 따옴 |
| 목적 | 타겟 웹앱의 로그를 모아 분석하고 5개 공격을 탐지·경보 |
| 범위 | 학습용 랩 규모(타겟 1대). 상용 SIEM(Wazuh) 구조를 **참고**하되 핵심 파이프라인만 직접 구현 |
| 환경 | Host-only 격리망 192.168.57.0/24 · 타겟 192.168.57.10 · 눈빛 SIEM VM(신규, 5주차 추가) |
| 언어 | Python |

**설계 철학:** 탐지 룰은 "그냥 이벤트를 쌓는 것"이 아니라 **실제로 답을 알고 싶은 질문**("누가 무차별 대입 했나?")에 매핑한다.

---

## 2. 구성 요소 (5개 모듈)

눈빛은 로그가 거쳐 가는 5단계로 이뤄진다. 동사로 읽으면 흐름이 그대로 보인다 — **모으고 → 다듬고 → 살피고 → 담고 → 알린다.**

| 모듈 | 역할 | Wazuh 대응 | 위치 |
|---|---|---|---|
| **Gather** | 타겟의 로그를 SIEM으로 전송(Push) | Agent | 타겟 VM |
| **Clean** | 제각각인 로그를 공통 스키마로 정규화 | Decoder | SIEM VM |
| **Watch** | 정규화된 이벤트에 탐지 룰 적용 → 경보 생성 | Rules | SIEM VM |
| **Keep** | 원본 이벤트·경보를 SQLite에 저장 | Indexer | SIEM VM |
| **Call** | 경보 조회·출력 | Dashboard | SIEM VM |

> **참고:** Gather만 유일하게 타겟 쪽에 있다. 나머지 뇌(Clean·Watch·Keep·Call)는 전부 SIEM VM. Gather는 Python으로 구현하되, `tail -F app.log | nc <SIEM> 5000` 같은 bash 한 줄로도 대체 가능(선택).

---

## 3. 데이터 흐름

```mermaid
flowchart LR
    subgraph TARGET["🎯 타겟 VM (192.168.57.10)"]
        APP[PHP 앱] -->|사건 기록| APPLOG["app.log<br/>(JSON)"]
        AP[Apache] -->|모든 요청| ACCLOG["access.log"]
        APPLOG --> G[Gather]
        ACCLOG --> G
    end

    subgraph SIEM["🛡️ 눈빛 SIEM VM"]
        RCV[수신] --> CLEAN[Clean<br/>정규화]
        CLEAN --> WATCH[Watch<br/>룰 엔진]
        WATCH -->|모든 이벤트| KEEP[(Keep<br/>SQLite)]
        WATCH -->|룰 매칭 시| KEEP
        KEEP --> CALL[Call<br/>조회·알림]
    end

    G -->|Push over network| RCV
```

흐름 요약:
1. 타겟에서 **Gather**가 app.log·access.log를 읽어 SIEM으로 **밀어보냄(Push)**
2. **Clean**이 두 로그를 공통 필드로 정규화 (app.log는 이미 JSON이라 거의 그대로, access.log만 파싱)
3. **Watch**가 탐지 룰 적용
4. **Keep**이 원본 이벤트는 `events` 테이블, 경보는 `alerts` 테이블에 저장
5. **Call**이 경보를 조회·출력

---

## 4. 탐지 룰 (공격 ↔ 로그 ↔ 룰)

3주차에 심은 5개 취약점을 역으로 탐지한다. **두 로그를 합쳐야 5개가 다 잡힌다** — 이것이 SIEM이 여러 소스를 모으는 이유.

| # | 공격 | 보는 로그 | 탐지 룰 | 질문형 |
|---|---|---|---|---|
| 1 | 무차별 대입 | app.log | 같은 IP, 5분 내 `LOGIN_FAIL` 5회↑ | "누가 비밀번호를 찍고 있나?" |
| 2 | SQL 인젝션 | access.log | 요청에 `' OR`, `--`, `UNION` 등 패턴 | "인젝션 시도가 있었나?" |
| 3 | XSS | access.log | 요청에 `<script`, `onerror=` 등 | "스크립트를 심으려 했나?" |
| 4 | 디렉터리 리스팅 | access.log | `GET /uploads/` → 200 + 디렉터리 응답 | "숨은 파일이 노출됐나?" |
| 5 | 파일 업로드 | app.log + access.log | `FILE_UPLOAD validated:false` + 업로드 `.php` 접근 | "웹셸이 올라오고 실행됐나?" |

**검증 포인트(정답지):** app.log의 `via:sql_injection` 라벨은 탐지 입력이 아니라 **정답지**로 쓴다. "access.log만 보고 내 SIEM이 인젝션을 잡았나? → 앱이 아는 정답과 맞나?"를 대조해 탐지가 실제로 동작함을 증명한다.

---

## 5. 저장소 설계 (SQLite)

파일 하나(`nunbit.db`)에 두 개의 테이블. *(5주차 구현 시 확정, 아래는 초안)*

**`events` — 정규화된 원본 이벤트**

| 컬럼 | 타입 | 설명 |
|---|---|---|
| id | INTEGER PK | 자동 증가 |
| ts | TEXT | 발생 시각(ISO 8601) |
| log_source | TEXT | `app` 또는 `access` |
| src_ip | TEXT | 출발지 IP |
| event_type | TEXT | `LOGIN_FAIL`, `HTTP_REQUEST` 등 |
| detail | TEXT | 추가 필드(JSON 그대로 보관) |
| raw | TEXT | 원본 로그 한 줄 |

**`alerts` — 생성된 경보**

| 컬럼 | 타입 | 설명 |
|---|---|---|
| id | INTEGER PK | 자동 증가 |
| ts | TEXT | 경보 시각 |
| rule_id | TEXT | 룰 식별자(예: `R1_BRUTEFORCE`) |
| severity | TEXT | low / medium / high |
| src_ip | TEXT | 관련 IP |
| summary | TEXT | 사람이 읽을 요약 |
| evidence | TEXT | 근거(관련 event id 목록 등) |

**SQLite를 고른 이유:** 탐지 룰의 핵심이 "**시간창 안에서 조건 걸고 집계**"(예: 5분 내 실패 5회)인데, 이게 SQL로 한 줄에 표현된다 — `SELECT COUNT(*) ... WHERE src_ip=? AND event_type='LOGIN_FAIL' AND ts > ?`. 상용 SIEM(스플렁크·엘라스틱)의 상관분석도 결국 이 패턴. 서버 설치 없이 파일 1개로 SQL을 연습할 수 있어 학습·관리 관점에서 유리.

---

## 6. 기술 선택 요약

| 결정 | 선택 | 핵심 이유 |
|---|---|---|
| 로그 전송 | **Push** (타겟 → SIEM) | 감시자가 피감시자에 접근하지 않음(격리 원칙). "길은 두고 정책(ufw)으로 통제" 철학과 일치 |
| 저장소 | **SQLite** | 시간창 집계·상관분석을 SQL로 표현. 파일 1개로 관리·질의 연습 |
| 언어 | **Python** | 로그 파싱·상태 로직·SQLite 기본 내장, 가독성 |
| 배포 규모 | 단일 SIEM VM | Wazuh의 "올인원"에 해당. 랩 1대에 적합(호스트 24GB) |

---

## 7. 기존 SIEM(Wazuh) vs 눈빛 비교

| 항목 | Wazuh | 눈빛 (Nunbit) |
|---|---|---|
| 구성 | 에이전트 + 중앙 3대(매니저·인덱서·대시보드) | 타겟 Gather + 단일 SIEM VM(Clean·Watch·Keep·Call) |
| 수집 | 에이전트가 암호화 Push(55000/TCP) | Gather가 Push |
| 정규화 | Decoder(XML 룰셋 수백 개) | Clean(JSON은 그대로 + access.log 파싱) |
| 탐지 | Rules(XML, 레벨·CDB·MITRE ATT&CK) | Watch(Python 룰 5개) |
| 저장 | Indexer(OpenSearch 검색엔진) | Keep(SQLite 파일 1개) |
| 시각화 | Dashboard(웹 UI, 차트) | Call(CLI 출력) |
| 규모 | 수천 엔드포인트, 클러스터·HA | 랩 1대, 학습용 |
| 강점 | 완성도·생태계·확장성 | **가볍고 내부가 투명** — 직접 만들어 전 과정을 이해 |

> **눈빛의 포지션:** Wazuh를 대체하려는 게 아니라, **SIEM의 핵심 파이프라인(수집→정규화→탐지→저장→조회)을 직접 구현해 원리를 체득**하는 것이 목적. "공격을 심고(3주차) → 탐지를 만들고(5주차) → 정답지로 검증한다"는 공격·방어 양면 경험이 이 프로젝트의 차별점.

---

*작성: 2026-12-30 · Blue Team Quest 4주차*
