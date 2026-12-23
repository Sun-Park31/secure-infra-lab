# [2026-12-24] CREATE TABLE IF NOT EXISTS가 기존 테이블의 스키마 변경을 반영하지 못함

## 1. 상황
- **주차/목표**: 2주차 - 공격 대상 웹앱(PHP + MariaDB) 로그인 시스템 구축
- **작업**: 로그인용으로 users 테이블에 `role` 컬럼을 추가한 새 schema.sql을 provision으로 적재

## 2. AI에게 한 요청
- **사용한 AI**: Claude (Opus 4.8)
- **프롬프트(요지)**: PHP + MariaDB 로그인 시스템(약한 로그인·SQL 인젝션 포함)을 완성 코드로 작성해달라. users 테이블에 role 등을 포함.

## 3. AI의 답과 틀린 지점
- **AI의 답**: 새 schema.sql에서 `CREATE TABLE IF NOT EXISTS users (... role VARCHAR(20) ...)` 로 작성
- **틀린 지점**: 1차 provision 때 `role` 컬럼이 없는 users 테이블이 이미 생성돼 있었다. `IF NOT EXISTS`는 테이블이 이미 존재하면 아무 동작도 하지 않으므로 `role` 컬럼이 추가되지 않았고, 이어지는 `INSERT (username, password, role)` 에서 실패했다.

## 4. 틀린 것을 알아차린 방법
- provision 출력: `ERROR 1054 (42S22) at line 9: Unknown column 'role' in 'INSERT INTO'`
- schema.sql에는 role 컬럼이 정의돼 있는데 "컬럼 없음" 에러 → 실제 DB의 테이블 구조가 schema.sql 정의와 다르다고 판단

## 5. 원인 분석
- **분류**: AI의 설계 누락
- `CREATE TABLE IF NOT EXISTS`는 "테이블 존재 여부"만 확인하고, 이미 있으면 구조(컬럼) 동기화를 하지 않는다.
- AI가 스키마를 변경(role 추가)하는 상황을 고려하지 않고 멱등성만 신경 썼다. **멱등성(여러 번 실행해도 안전)과 구조 동기화(최신 정의 반영)는 다른 문제**다.

## 6. 해결 과정
1. 실제 테이블 구조가 옛 버전임을 확인 (ERROR 1054)
2. 구조가 바뀌는 테이블(users, login_attempts)은 MariaDB의 `CREATE OR REPLACE TABLE`로 재생성하도록 변경 — 있으면 드롭 후 새 구조로 생성
3. 사용자 작성 데이터가 쌓이는 posts 테이블은 `CREATE TABLE IF NOT EXISTS`로 유지(보존)
4. `INSERT IGNORE` → `INSERT` (테이블을 새로 만들므로 중복 걱정 없음)
5. 재배포 후 role 컬럼 반영 및 시드 데이터 적재 성공

## 7. 배운 점
- 스키마를 바꿀 때는 **재생성(CREATE OR REPLACE / DROP+CREATE)** 이나 **마이그레이션(ALTER TABLE)** 이 필요하다. `IF NOT EXISTS`만으로는 변경이 반영되지 않는다.
- 멱등성과 구조 동기화를 구분한다: "여러 번 돌려도 안전"이 "최신 정의대로 맞춰짐"을 보장하지 않는다.
- 재생성 가능한 시드/상태 테이블과, 보존해야 할 사용자 데이터 테이블을 나눠서 다룬다.
