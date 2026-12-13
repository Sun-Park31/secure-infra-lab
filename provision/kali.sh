#!/usr/bin/env bash
# 공격용 VM 초기 설정
set -euo pipefail

# Kali는 NetworkManager가 네트워크를 관리해서
# Vagrant의 private_network 설정만으로는 eth1에 IP가 붙지 않음
# → NetworkManager에 격리망 전용 연결(lab-net)을 직접 만들어 줌
# (자세한 과정: logs/ 의 Kali 고정 IP 문제 해결 로그 참고)

echo "[kali] 격리망 IP 설정: ${KALI_IP}/${LAB_PREFIX} (eth1)"

# 재실행해도 결과가 같도록(멱등성) 기존 lab-net이 있으면 지우고 새로 만듦
nmcli connection delete lab-net >/dev/null 2>&1 || true

nmcli connection add type ethernet ifname eth1 con-name lab-net \
  ipv4.method manual ipv4.addresses "${KALI_IP}/${LAB_PREFIX}" \
  ipv4.never-default yes \
  ipv6.method disabled \
  connection.autoconnect-priority 10

nmcli connection up lab-net

echo "[kali] 공격용 VM 준비 완료 (도구는 Kali 기본 포함)"
