<?php
// 취약점별 플래그 (학습용 랩이라 코드에 포함. 공격 성공 증거 역할)
return [
    'weak_login'        => 'FLAG{w3ak_login_no_lockout}',
    'sql_injection'     => 'FLAG{sqli_auth_bypass}',
    'stored_xss'        => 'FLAG{stored_xss_cookie}',    // 게시판 단계
    'directory_listing' => 'FLAG{dir_listing_exposed}',  // Apache 설정 단계
    'file_upload'       => 'FLAG{webshell_upload}',       // 업로드 단계
];
