#!/usr/bin/env bash
# 공격용 VM 초기 설정
set -euo pipefail

# Kali는 NetworkManager가 네트워크를 관리해서
# Vagrant의 private_network 설정만으로는 eth1에 IP가 붙지 않음
# → NetworkManager에 격리망 전용 연결(lab-net)을 직접 만들어 줌
echo "[kali] 격리망 IP 설정: ${KALI_IP}/${LAB_PREFIX} (eth1)"
nmcli connection delete lab-net >/dev/null 2>&1 || true
nmcli connection add type ethernet ifname eth1 con-name lab-net \
  ipv4.method manual ipv4.addresses "${KALI_IP}/${LAB_PREFIX}" \
  ipv4.never-default yes \
  ipv6.method disabled \
  connection.autoconnect-priority 10
nmcli connection up lab-net

# 한글 폰트 설치 (공격 대상 웹앱이 한글이라 Firefox 렌더링용)
# 이미 있으면 건너뜀(재배포 빠르게)
if ! fc-list | grep -qi nanum; then
  echo "[kali] 한글 폰트(fonts-nanum) 설치"
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -y
  apt-get install -y fonts-nanum
  fc-cache -f
else
  echo "[kali] 한글 폰트 이미 설치됨 - 생략"
fi

echo "[kali] 공격용 VM 준비 완료 (도구는 Kali 기본 포함)"
