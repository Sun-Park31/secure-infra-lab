<?php
// JSON 구조화 로깅 — 한 줄에 한 이벤트. 5주차 SIEM이 그대로 파싱.
function app_log(array $data): void {
    $base = [
        'time' => date('c'),                       // ISO 8601
        'ip'   => $_SERVER['REMOTE_ADDR'] ?? '-',
        'mode' => (defined('VULN_MODE') && VULN_MODE) ? 'vuln' : 'safe',
    ];
    $line = json_encode(array_merge($base, $data), JSON_UNESCAPED_UNICODE) . "\n";
    @file_put_contents('/var/log/btq/app.log', $line, FILE_APPEND | LOCK_EX);
}
