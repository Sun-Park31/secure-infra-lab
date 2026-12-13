# 🛡️ secure-infra-lab

> **Blue Team Quest** - 내가 만든 웹앱을 직접 공격하고, 그 공격을 탐지하고 막는 보안 시스템을 AI와 함께 만드는 13주 프로젝트 (2026.12 - 2027.03)

🌐 **포트폴리오**: [sun-park31.github.io](https://sun-park31.github.io)

---

## 📍 진행 상황

| 주차 | 단계 | 상태 | 폴더 |
|---|---|---|---|
| 1주 | 준비 - 격리된 실습 랩, GitHub | 🔄 진행 중 | [`Vagrantfile`](./Vagrantfile) · [`provision/`](./provision) |
| 2-4주 | 공격 대상 웹앱 | ⏳ 예정 | `webapp/` |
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
| Kali → 공격 대상 통신 | ✅ 가능 | - |
| 공격 대상 → Kali 통신 | ✅ 가능 | - |
| 공격 대상 → 외부 인터넷 | ❌ 차단 | - |
| `vagrant ssh` 접속 | ✅ 가능 | - |
| `destroy` → `up` 재구축 후 위 결과 동일 | ✅ 동일 | - |

---

## 🧭 설계 결정

| 항목 | 결정 | 이유 |
|---|---|---|
| 랩 구축 | Vagrant + VirtualBox | 랩 전체를 `vagrant up` 한 번으로 재구축하기 위해 (Infrastructure as Code) |
| 가상화 방식 | 컨테이너가 아닌 VM | 취약한 서버를 직접 공격하므로, 커널을 공유하지 않는 VM으로 격리 수준을 높임 |
| 공격용 VM | Kali Linux | 공격 도구가 기본 포함되어 있음 |
| 공격 대상 | Ubuntu 24.04 | 과제 조건 |
| 로그 수집 서버 | 별도 VM으로 분리 (5주차) | 공격자가 침투 후 로그를 지워도 증거가 남도록 공격 대상과 분리 |
| 구성도 | Mermaid | 랩처럼 구성도도 코드로 관리 (Diagram as Code) |
| 로그 파일 이름 | `YYYY-MM-DD-영어-제목.md` | ISO 8601 날짜로 시간순 정렬, 제목으로 내용 파악 |
| 커밋 메시지 | Conventional Commits | `타입(범위): 요약` 형식으로 변경 이력 추적 |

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
├── Vagrantfile       # 랩 정의
├── provision/        # VM별 초기 설정 스크립트
├── logs/             # 문제 해결 로그
├── webapp/           # (2주차) 공격 대상 웹앱
├── siem/             # (5주차) 직접 만드는 SIEM
├── ml/               # (9주차) ML 이상 탐지
└── soar/             # (11주차) 직접 만드는 SOAR
```

---

<sub>Made by [Sun-Park31](https://github.com/Sun-Park31) · with Claude (Opus 5.5)</sub>
