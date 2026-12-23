#!/usr/bin/env bash
# 공격 대상 서버 (LAMP) 초기 설정
# 설계: 방화벽은 켜둔 채, apt에 필요한 포트만 "임시로" 열고 trap으로 무조건 닫음(Fail-Closed)
set -euo pipefail

# ---------- 1. 방화벽 기본 규칙 (격리 유지) ----------
echo "[target] 1. 방화벽 기본 규칙 설정 (lab subnet: ${LAB_SUBNET})"
ufw --force reset
ufw default deny incoming
ufw default deny outgoing
ufw allow 22/tcp                      # vagrant ssh (응답은 stateful로 자동 허용)
ufw allow out 67/udp                  # NAT DHCP 갱신
ufw allow from "${LAB_SUBNET}"        # Kali·호스트에서 들어오는 것 (80 포함)
ufw allow out to "${LAB_SUBNET}"      # 격리망으로 나가는 것
ufw --force enable

# ---------- 2. apt용 임시 개방 + 정리 예약 ----------
# 스크립트가 어떻게 끝나든(성공/실패) 임시 규칙은 반드시 제거된다
cleanup_apt_rules() {
  echo "[target] (cleanup) apt용 임시 방화벽 규칙 제거"
  ufw delete allow out 53/udp  2>/dev/null || true
  ufw delete allow out 53/tcp  2>/dev/null || true
  ufw delete allow out 80/tcp  2>/dev/null || true
  ufw delete allow out 443/tcp 2>/dev/null || true
}
trap cleanup_apt_rules EXIT

echo "[target] 2. 패키지 설치용 임시 개방 (DNS 53, HTTP 80, HTTPS 443)"
ufw allow out 53/udp
ufw allow out 53/tcp
ufw allow out 80/tcp
ufw allow out 443/tcp

# ---------- 3. LAMP 설치 (인터넷 필요 구간) ----------
echo "[target] 3. LAMP 설치"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y apache2 mariadb-server php libapache2-mod-php php-mysql

# ---------- 4. MariaDB: DB·계정 생성 (root는 unix_socket 인증) ----------
echo "[target] 4. MariaDB 초기화 (DB: ${DB_NAME}, USER: ${DB_USER})"
systemctl enable --now mariadb
mysql <<SQL
CREATE DATABASE IF NOT EXISTS ${DB_NAME} CHARACTER SET utf8mb4;
CREATE USER IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON ${DB_NAME}.* TO '${DB_USER}'@'localhost';
FLUSH PRIVILEGES;
SQL

# 스키마·초기 데이터 적재 (멱등: 스키마는 IF NOT EXISTS / INSERT IGNORE)
if [ -f /tmp/webapp/sql/schema.sql ]; then
  echo "[target]   schema.sql 적재"
  mysql "${DB_NAME}" < /tmp/webapp/sql/schema.sql
fi

# ---------- 5. DB 접속 설정 생성 (웹 루트 밖, 깃에 없음) ----------
echo "[target] 5. DB 접속 설정 생성 (/etc/btq/config.php)"
install -d -m 750 /etc/btq
cat > /etc/btq/config.php <<PHP
<?php
// 이 파일은 provision 시 settings.yml 값으로 자동 생성됨 (저장소에 없음)
return [
  'db_host' => '127.0.0.1',
  'db_name' => '${DB_NAME}',
  'db_user' => '${DB_USER}',
  'db_pass' => '${DB_PASSWORD}',
];
PHP
chown root:www-data /etc/btq /etc/btq/config.php
chmod 640 /etc/btq/config.php          # www-data는 읽기만, 웹으로는 노출 안 됨

# ---------- 6. VULN_MODE 환경변수 (Apache SetEnv) ----------
echo "[target] 6. VULN_MODE=${VULN_MODE} 설정"
cat > /etc/apache2/conf-available/btq-env.conf <<CONF
SetEnv VULN_MODE ${VULN_MODE}
CONF
a2enconf btq-env >/dev/null

# ---------- 7. 웹앱 배포 (/tmp/webapp -> /var/www/html) ----------
echo "[target] 7. 웹앱 배포"
if [ -d /tmp/webapp ] && [ -n "$(ls -A /tmp/webapp 2>/dev/null)" ]; then
  rm -rf /var/www/html/*                # 기본 index.html 포함 정리
  cp -r /tmp/webapp/. /var/www/html/
  rm -rf /var/www/html/sql              # 스키마는 웹으로 서비스하지 않음
  chown -R www-data:www-data /var/www/html
fi

systemctl restart apache2
echo "[target] 완료 — http://${LAB_SUBNET%.*}.10/ (호스트/Kali에서 접속)"
ufw status verbose

# (스크립트 종료 시 trap이 임시 규칙 제거 -> 외부 통신 다시 차단)
