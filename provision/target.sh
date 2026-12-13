#!/usr/bin/env bash
# 공격 대상 서버 초기 설정
set -euo pipefail

echo "[target] 1. 패키지 설치 (인터넷이 필요하므로 차단 전에 실행)"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y ufw

echo "[target] 2. 방화벽: 격리망 외 외부 통신 차단 (lab subnet: ${LAB_SUBNET})"
# TODO: 직접 작성하기
#  - 들어오는 것 / 나가는 것 기본 정책
#  - vagrant ssh가 끊기지 않게
#  - 격리망(LAB_SUBNET)으로 나가는 건 허용
#  - 확인 질문 없이 켜기

echo "[target] 완료"
