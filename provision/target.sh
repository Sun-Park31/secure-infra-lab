#!/usr/bin/env bash
# 공격 대상 서버 (LAMP) 초기 설정
# - 방화벽은 켜둔 채, apt에 필요한 포트만 "임시로" 열고 trap으로 무조건 닫음(Fail-Closed)
# - LAMP가 이미 깔려 있으면 apt 생략(재배포 빠르게)
set -euo pipefail

# ---------- 1. 방화벽 기본 규칙 (격리 유지, 항상 실행) ----------
echo "[target] 1. 방화벽 기본 규칙 (lab subnet: ${LAB_SUBNET})"
ufw --force reset
ufw default deny incoming
ufw default deny outgoing
ufw allow 22/tcp
ufw allow out 67/udp
ufw allow from "${LAB_SUBNET}"
ufw allow out to "${LAB_SUBNET}"
ufw --force enable

# ---------- 2. LAMP 설치 (없을 때만, 임시 개방 + Fail-Closed) ----------
if ! command -v apache2 >/dev/null 2>&1; then
  echo "[target] 2. LAMP 설치 (임시 방화벽 개방)"
  cleanup_apt_rules() {
    echo "[target] (cleanup) apt용 임시 방화벽 규칙 제거"
    ufw delete allow out 53/udp  2>/dev/null || true
    ufw delete allow out 53/tcp  2>/dev/null || true
    ufw delete allow out 80/tcp  2>/dev/null || true
    ufw delete allow out 443/tcp 2>/dev/null || true
  }
  trap cleanup_apt_rules EXIT
  ufw allow out 53/udp; ufw allow out 53/tcp; ufw allow out 80/tcp; ufw allow out 443/tcp
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -y
  apt-get install -y apache2 mariadb-server php libapache2-mod-php php-mysql
  cleanup_apt_rules
  trap - EXIT
else
  echo "[target] 2. LAMP 이미 설치됨 - apt 생략"
fi

# ---------- 3. MariaDB: DB·계정·스키마 (멱등) ----------
echo "[target] 3. MariaDB 초기화 (DB: ${DB_NAME}, USER: ${DB_USER})"
systemctl enable --now mariadb
mysql <<SQL
CREATE DATABASE IF NOT EXISTS ${DB_NAME} CHARACTER SET utf8mb4;
CREATE USER IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON ${DB_NAME}.* TO '${DB_USER}'@'localhost';
FLUSH PRIVILEGES;
SQL
if [ -f /tmp/webapp/sql/schema.sql ]; then
  echo "[target]   schema.sql 적재"
  mysql "${DB_NAME}" < /tmp/webapp/sql/schema.sql
fi

# ---------- 4. DB 접속 설정 (웹 루트 밖) ----------
echo "[target] 4. DB 접속 설정 생성 (/etc/btq/config.php)"
install -d -m 750 /etc/btq
cat > /etc/btq/config.php <<PHP
<?php
return [
  'db_host' => '127.0.0.1',
  'db_name' => '${DB_NAME}',
  'db_user' => '${DB_USER}',
  'db_pass' => '${DB_PASSWORD}',
];
PHP
chown root:www-data /etc/btq /etc/btq/config.php
chmod 640 /etc/btq/config.php

# ---------- 5. VULN_MODE 환경변수 ----------
echo "[target] 5. VULN_MODE=${VULN_MODE} 설정"
cat > /etc/apache2/conf-available/btq-env.conf <<CONF
SetEnv VULN_MODE ${VULN_MODE}
AddDefaultCharset UTF-8
CONF
a2enconf btq-env >/dev/null

# 서버 버전 노출 숨김: 데비안 기본 security.conf가 ServerTokens를 설정하므로 거기서 변경
# (conf 파일은 알파벳 순으로 읽혀 나중 값이 이기므로, 원래 위치에서 바꿔야 적용됨)
sed -i -E 's/^[[:space:]]*ServerTokens[[:space:]].*/ServerTokens Prod/'      /etc/apache2/conf-available/security.conf
sed -i -E 's/^[[:space:]]*ServerSignature[[:space:]].*/ServerSignature Off/' /etc/apache2/conf-available/security.conf

# ---------- 6. 앱 로그 디렉터리 ----------
echo "[target] 6. 앱 로그 디렉터리 (/var/log/btq)"
install -d -m 750 -o www-data -g www-data /var/log/btq

# ---------- 7. 웹앱 배포 ----------
echo "[target] 7. 웹앱 배포"
if [ -d /tmp/webapp ] && [ -n "$(ls -A /tmp/webapp 2>/dev/null)" ]; then
  rm -rf /var/www/html/*
  cp -r /tmp/webapp/. /var/www/html/
  rm -rf /var/www/html/sql
  chown -R www-data:www-data /var/www/html
fi

# ---------- 8. uploads: 업로드 취약점 + 디렉터리 노출 ----------
echo "[target] 8. uploads 디렉터리 및 노출 설정 (VULN_MODE=${VULN_MODE})"
install -d -o www-data -g www-data /var/www/html/uploads

# 디렉터리 노출 시 발견되는 민감 파일 (플래그)
cat > /var/www/html/uploads/secret_memo.txt <<MEMO
내부 메모 — 외부에 노출되면 안 되는 파일입니다.
FLAG{dir_listing_exposed}
MEMO
chown www-data:www-data /var/www/html/uploads/secret_memo.txt

# 파일 업로드(웹셸) 성공 시 읽히는 플래그: 웹 루트 밖, www-data 읽기 전용
install -d -o root -g www-data -m 750 /opt/btq
echo 'FLAG{webshell_upload}' > /opt/btq/flag_upload.txt
chown root:www-data /opt/btq/flag_upload.txt
chmod 640 /opt/btq/flag_upload.txt

# VULN_MODE에 따라 디렉터리 목록(Indexes)·PHP 실행 토글
if [ "${VULN_MODE}" = "on" ]; then
  INDEXOPT="+Indexes"      # 취약: 목록 노출
  PHPLINE=""               # 취약: uploads 내 PHP 실행 허용(웹셸)
else
  INDEXOPT="-Indexes"      # 안전: 목록 숨김
  PHPLINE="php_admin_flag engine off"   # 안전: uploads 내 PHP 실행 차단
fi
cat > /etc/apache2/conf-available/btq-uploads.conf <<CONF
<Directory /var/www/html/uploads>
    Options ${INDEXOPT}
    AllowOverride None
    Require all granted
    ${PHPLINE}
</Directory>
CONF
a2enconf btq-uploads >/dev/null

systemctl restart apache2
echo "[target] 완료 — http://${LAB_SUBNET%.*}.10/"
