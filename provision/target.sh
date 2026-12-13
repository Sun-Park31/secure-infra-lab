#!/usr/bin/env bash
# 공격 대상 서버 초기 설정
set -euo pipefail

echo "[target] 1. 패키지 설치 (인터넷이 필요하므로 차단 전에 실행)"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y ufw

echo "[target] 2. 방화벽: 격리망 외 외부 통신 차단 (lab subnet: ${LAB_SUBNET})"

# 재실행해도 결과가 같도록(멱등성) 규칙 초기화
ufw --force reset

# 기본 정책: 들어오는 것, 나가는 것 모두 차단
ufw default deny incoming
ufw default deny outgoing

# vagrant ssh 유지 (NAT 포트포워딩으로 들어오는 SSH)
# 응답 패킷은 ufw가 상태 기반(stateful)이라 자동 허용
ufw allow 22/tcp

# NAT 카드의 DHCP 갱신 허용 (막으면 임대 만료 후 IP가 사라져 vagrant ssh가 끊김)
ufw allow out 67/udp

# 격리망(Kali, 호스트, 추후 수집 서버)과는 양방향 허용
ufw allow from "${LAB_SUBNET}"
ufw allow out to "${LAB_SUBNET}"

# 허용 규칙을 다 넣은 뒤 마지막에 켜기 (확인 질문 없이)
ufw --force enable
ufw status verbose

echo "[target] 완료"
