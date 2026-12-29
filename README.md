# 🛡️ secure-infra-lab

> **Blue Team Quest** - 내가 만든 웹앱을 직접 공격하고, 그 공격을 탐지하고 막는 보안 시스템을 AI와 함께 만드는 13주 프로젝트 (2026.12 - 2027.03)

🌐 **포트폴리오**: [sun-park31.github.io](https://sun-park31.github.io)

---

## 📍 진행 상황

| 주차 | 단계 | 상태 | 폴더 |
|---|---|---|---|
| 1주 | 준비 - 격리된 실습 랩, GitHub | ✅ 완료 | [`Vagrantfile`](./Vagrantfile) · [`provision/`](./provision) |
| 2-4주 | 공격 대상 웹앱 | ✅ 완료 | [`webapp/`](./webapp) · [`attacks/`](./attacks) |
| 5-8주 | 직접 만드는 SIEM | ⏳ 예정 | `siem/` |
| 9-10주 | ML 이상 탐지 | ⏳ 예정 | `ml/` |
| 11-12주 | 직접 만드는 SOAR | ⏳ 예정 | `soar/` |
| 13주 | 완성 - 포트폴리오 공개 | ⏳ 예정 | - |

📝 **문제 해결 로그**: [`logs/`](./logs) - AI가 틀린 순간과 그것을 해결한 과정의 기록

---

## 🗺️ 랩 구성도

```mermaid
flowchart LR
    subgraph host["🖥️ 호스트 PC (Windows · VirtualBox · Vagrant)"]
        subgraph isolated["🔒 격리 네트워크 - 인터넷 연결 없음"]
            kali["⚔️ 공격용 VM<br/>Kali Linux"]
            target["🎯 공격 대상<br/>Ubuntu 24.04"]
            siem["📊 로그 수집 서버<br/>(5주차 추가 예정)"]
        end
    end

    kali -->|공격| target
    target -.->|로그 전송| siem

    style siem stroke-dasharray: 5 5
```

> 공개 저장소이므로 IP 주소, 계정 정보 등 내부 정보는 구성도에 표기하지 않습니다.

---

## 🚀 실행 방법

### 준비물
- [VirtualBox](https://www.virtualbox.org/)
- [Vagrant](https://developer.hashicorp.com/vagrant)
- 권장 사양: RAM 16GB 이상

### 랩 생성
```bash
git clone https://github.com/Sun-Park31/secure-infra-lab.git
cd secure-infra-lab
vagrant up
```

> IP 대역을 바꾸고 싶다면 `settings.example.yml`을 `settings.yml`로 복사해 값을 수정하세요.
> `settings.yml`이 없으면 예시 파일의 값으로 랩이 만들어집니다. (`settings.yml`은 저장소에 올라가지 않습니다)

### 접속
```bash
vagrant ssh kali      # 공격용 VM
vagrant ssh target    # 공격 대상 VM
```

### 재구축
```bash
vagrant destroy -f
vagrant up
```

---

## ✅ 격리 검증 체크리스트

| 확인 항목 | 기대 결과 | 결과 |
|---|---|---|
| Kali → 공격 대상 통신 | ✅ 가능 | ✅ 통과 |
| 공격 대상 → Kali 통신 | ✅ 가능 | ✅ 통과 |
| 공격 대상 → 외부 인터넷 | ❌ 차단 | ✅ 통과 (100% packet loss) |
| `vagrant ssh` 접속 | ✅ 가능 | ✅ 통과 |
| `destroy` → `up` 재구축 후 위 결과 동일 | ✅ 동일 | ✅ 통과 |

```bash
# 검증 명령 (호스트에서 실행)
vagrant ssh target -c "ip -br a"
vagrant ssh target -c "ping -c 3 8.8.8.8"        # 실패해야 정상
vagrant ssh kali   -c "ping -c 3 <TARGET_IP>"
vagrant ssh target -c "ping -c 3 <KALI_IP>"
```

---

## 🧭 설계 결정

| 항목 | 결정 | 이유 |
|---|---|---|
| 랩 구축 | Vagrant + VirtualBox | 랩 전체를 `vagrant up` 한 번으로 재구축하기 위해 (Infrastructure as Code) |
| 가상화 방식 | 컨테이너가 아닌 VM | 취약한 서버를 직접 공격하므로, 커널을 공유하지 않는 VM으로 격리 수준을 높임 |
| 공격용 VM | Kali Linux | 공격 도구가 기본 포함되어 있음 |
| 공격 대상 | Ubuntu 24.04 | 과제 조건 |
| 로그 수집 서버 | 별도 VM으로 분리 (5주차) | 공격자가 침투 후 로그를 지워도 증거가 남도록 공격 대상과 분리 |
| 격리망 | VirtualBox Host-only | VM끼리 통신하면서 호스트 브라우저로도 웹앱을 확인하기 위해 (Internal Network는 호스트 접근 불가) |
| 외부 통신 차단 | 공격 대상 VM 내부 방화벽(ufw)으로 이그레스 차단 | 경로를 없애기보다 경로는 두고 정책으로 통제하는 운영 방식을 택함. 허용: SSH 수신, NAT DHCP 갱신, 격리망 양방향 / 그 외 송수신 차단 |
| Kali 외부 통신 | 허용 | 공격 도구 업데이트를 위해 인터넷 유지. 공격 대상만 엄격히 차단 |
| IP 관리 | `settings.yml`로 분리 (깃 제외) | 내부 IP를 공개 저장소에 올리지 않으면서, 값은 한 곳에서 관리 |
| Kali 네트워크 설정 | provision에서 `nmcli`로 고정 IP 지정 | Kali는 NetworkManager가 네트워크를 관리해 `private_network`만으로는 IP가 붙지 않음 ([로그](./logs/2026-12-14-kali-eth1-no-ip.md)) |
| 호스트 폴더 공유 | 비활성화 (`synced_folder disabled`) | 공격 대상 VM이 호스트 파일에 접근하지 못하도록 |
| 구성도 | Mermaid | 랩처럼 구성도도 코드로 관리 (Diagram as Code) |
| 로그 파일 이름 | `YYYY-MM-DD-영어-제목.md` | ISO 8601 날짜로 시간순 정렬, 제목으로 내용 파악 |
| 커밋 메시지 | Conventional Commits | `타입(범위): 요약` 형식으로 변경 이력 추적 |
| 웹앱 언어 | PHP | 이론만 알던 언어를 직접 써보기 위해. 웹 취약점 학습 자료가 많고, 업로드한 파일이 바로 실행되는 구조라 파일 업로드 취약점을 교과서적으로 재현할 수 있음 |
| DB | MariaDB | 실무에서 널리 쓰이고 수업에서 다룬 DB. SQL 인젝션으로 DB 구조(information_schema)까지 조회하는 실습이 가능 |
| 웹 서버 | Apache | 1차 팀 프로젝트에서 Nginx를 다뤄봤으므로 이번엔 Apache를 경험. PHP를 모듈로 바로 연결할 수 있고, 디렉터리 노출 취약점을 설정 한 줄로 재현 가능 |
| 코드 배포 | Vagrant file provisioner | 읽기 전용 공유 폴더는 공격 대상이 호스트 파일에 접근하는 경로가 되고, 수동 업로드는 재구축 자동화 목적에 맞지 않음. 코드 수정 시마다 provision이 필요한 불편을 감수하고 격리와 재현성을 우선함 |
| 취약/안전 전환 | VULN_MODE 환경변수, 기본 취약 | 코드·설정 분리. 같은 공격을 두 모드에서 비교 |
| DB 비밀번호 | settings.yml로 관리(깃 제외) | provision·웹앱이 공유하되 공개 저장소에 노출 안 함 |
| 앱 로그 | JSON 구조화 로깅 | 5주차 SIEM이 파싱하기 쉽게 |
| 플래그 | 코드/DB에 포함 | 학습용 랩이라 "공격 성공 증거" 역할 |
| Kali 한글 폰트 | kali.sh provision에 포함 | 공격 대상이 한글 웹앱. 수동 설치는 재구축 때 사라짐 |
| 응답 charset | AddDefaultCharset UTF-8 | 인코딩 추측에 의한 XSS 벡터 방지 |

## 🎯 공격 대상 웹앱 (2-4주차)
- 의도한 취약점 5개 + 취약/안전 모드 전환. 상세: [docs/VULNERABILITIES.md](./docs/VULNERABILITIES.md)
- 자동 공격 스크립트: `attacks/attack.sh http://<target-ip>` (Kali에서 실행)

### ⚠️ 알고 있는 한계
- 외부 통신 차단은 **VM 내부 방화벽**이므로, 공격자가 공격 대상의 root 권한을 얻으면 해제할 수 있다.
- 실무에서는 서버 밖의 통제(네트워크 방화벽, 보안 그룹 등)를 함께 두는 **심층 방어**가 필요하다. 추후 호스트 측 통제 추가를 검토한다.

---

## 📝 문제 해결 로그

| 날짜 | 제목 |
|---|---|
| 2026-12-13 | [.gitignore가 문제 해결 로그 폴더(logs/)를 통째로 막고 있었음](./logs/2026-12-13-gitignore-blocks-logs-folder.md) |
| 2026-12-14 | [Kali VM의 격리망 카드(eth1)에 IP가 붙지 않음](./logs/2026-12-14-kali-eth1-no-ip.md) |
| 2026-12-24 | [CREATE TABLE IF NOT EXISTS가 스키마 변경을 반영하지 못함](./logs/2026-12-24-schema-if-not-exists-no-migration.md) |
| 2026-12-27 | [자동 공격 스크립트의 무차별 대입이 이후 공격 단계를 막음](./logs/2026-12-27-attack-script-lockout-blocks-later-steps.md) |
| 2026-12-28 | [서버 버전 숨김 설정이 Apache 기본 security.conf에 덮어써짐](./logs/2026-12-28-servertokens-overridden-by-security-conf.md) |

---

## 📏 지키는 규칙

- 공격은 내 PC 안의 격리된 실습 랩에서만 합니다.
- 취약점을 넣은 웹앱은 인터넷에 공개하지 않습니다.
- 비밀번호, API 키, 내부 IP, 원본 로그는 저장소에 올리지 않습니다.
- AI가 만든 코드는 내가 설명할 수 있을 때만 커밋합니다.
- 문제 해결 로그는 주 2건 이상 남깁니다.

---

## 📁 폴더 구조

```
secure-infra-lab/
├── Vagrantfile            # 랩 정의
├── settings.example.yml   # IP 설정 예시 (실제 값은 settings.yml, 깃 제외)
├── PLAN.md                # 프로젝트 계획서
├── provision/             # VM별 초기 설정 스크립트
├── webapp/                # (2주차) 공격 대상 웹앱
├── attacks/               # (3주차) 자동 공격 스크립트
├── docs/                  # 설계·취약점 문서
├── logs/                  # 문제 해결 로그
├── siem/                  # (5주차) 직접 만드는 SIEM
├── ml/                    # (9주차) ML 이상 탐지
└── soar/                  # (11주차) 직접 만드는 SOAR
```

---

<sub>Made by [Sun-Park31](https://github.com/Sun-Park31) · with Claude (Opus 5.5)</sub>
