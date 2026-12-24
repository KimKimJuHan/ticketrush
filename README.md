# TicketRush: 트래픽이 몰려도 중복 판매하지 않는 콘서트 예매 서버

![CI](https://github.com/KimKimJuHan/ticketrush/actions/workflows/ci.yml/badge.svg)

티켓 오픈 직후 1,000명이 좌석 100석에 동시에 몰리는 상황을 재현하고, 중복 판매 0건과 응답 p95 0.5초를 목표로 설계·측정·개선한 기록입니다.

개인 프로젝트이며 2026년 11월에 시작했습니다. 지금은 로컬 환경에서 좌석 잠금 적용과 전후 비교 측정까지 마쳤고, AWS 배포는 다음 단계입니다.

## 목표 (SLO)

| 지표 | 목표 | 측정값 | 결과 |
| --- | --- | --- | --- |
| 좌석 중복 판매 | 0건 | 0건 | 달성 |
| 거짓 성공 (선점 성공 응답 후 좌석을 빼앗김) | 0건 | 0건 (비관적 락, [ADR-0007](docs/adr/0007-pessimistic-seat-lock.md)) | 달성 |
| 예매 API p95 (동시 1,000명) | 500ms 이하 | 1,573ms (잠금 적용 전, 워밍업 후) | 미달 |
| 좌석 조회 API p95 (동시 1,000명) | 200ms 이하 | 1,392ms (잠금 적용 전, 워밍업 후) | 미달 |
| 요청 성공률 (5xx 제외) | 99.9% 이상 | 100% (5xx 0건) | 달성 |

## 기술 스택

Java 21 · Spring Boot · Spring Security(JWT) · Spring Data JPA · PostgreSQL · Redis · Flyway · Testcontainers · GitHub Actions · Docker Compose · Prometheus · Grafana · k6

## 설계 문서

| 문서 | 내용 |
| --- | --- |
| [ERD](docs/design/erd.md) | 테이블 구조와 설계 이유 |
| [좌석 상태 전이](docs/design/seat-state.md) | AVAILABLE → HELD → SOLD 규칙과 동시성 위험 지점 |
| [API 명세 v1](docs/api/api-v1.md) | 엔드포인트, 에러 코드 |
| [결정 기록 (ADR)](docs/adr/) | 주요 기술 결정과 이유 (관측성: ADR-0005, 부하 테스트: ADR-0006, 좌석 잠금: ADR-0007) |
| [부하 테스트](loadtest/README.md) | k6 시나리오, 실행 방법, 결과 읽는 법 |

## 로컬 실행

필요: JDK 21, Docker Desktop

```bash
./gradlew bootRun          # compose.yaml의 PostgreSQL·Redis가 자동으로 함께 뜬다
curl localhost:8080/actuator/health
```

테스트 (Docker 필요, Testcontainers가 실제 DB를 띄움):
```bash
./gradlew test
```

## 관측성 스택으로 실행 (부하 테스트용)

앱·DB·Redis·Prometheus·Grafana를 한 번에 띄운다. 필요: Docker Desktop

```bash
docker compose -f deploy/local/compose.yaml up -d --build
```

| 서비스 | 주소 |
| --- | --- |
| API | http://localhost:8080 |
| Grafana (대시보드 "TicketRush 개요") | http://localhost:3000 (admin / admin) |
| Prometheus | http://localhost:9090 |

## 부하 테스트

1,000명이 동시에 좌석 100석에 몰리는 상황을 k6로 재현하고, 끝난 뒤 DB 정합성까지 검사한다.

```powershell
./loadtest/run.ps1        # 스택 확인 → 시드 → k6 → 정합성 검증
```

자세한 내용: [loadtest/README.md](loadtest/README.md)

| 측정 | 거짓 성공 | 선점 p95 | 리포트 |
| --- | --- | --- | --- |
| 기준선 (잠금 없음, 5회) | 회차당 1~9명 | 2.0~5.1초 | [11/19](docs/perf/2026-11-19-hot-seat-baseline.md) |
| 비관적 락 (3회) | 0명 | 같은 조건의 잠금 없음과 차이 1~6% | [11/20](docs/perf/2026-11-20-pessimistic-lock.md) |

중복 판매는 처음부터 DB 제약조건이 막았다. 잠금으로 해결한 것은 "선점 성공"을 받고도 결제 단계에서 좌석을 잃는 문제다. 응답시간 SLO 미달의 원인은 잠금이 아니라 DB 커넥션 풀(10개) 대기와 CPU 포화로 확인됐다.

## 진행 기록

| 시기 | 단계 |
| --- | --- |
| 2026.11 | 설계(ERD, API, ADR), CI, 중복 판매 방지 제약조건 테스트 |
| 2026.11 | 공연 조회, 좌석 조회, 로그인(JWT), 좌석 선점, 예매 확정 |
| 2026.11 | Docker 이미지, Prometheus·Grafana, 첫 k6 부하 테스트(잠금 없는 기준선) |
| 2026.11 | 좌석 선점에 비관적 락 적용, 잠금 없음과 비교 측정 |
| 예정 | Terraform으로 AWS 구축, 부하 발생기를 분리해 다시 측정, 장애 실험 |
