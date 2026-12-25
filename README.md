# JU AI Collaboration

ChatGPT와 Claude가 함께 쓰는 설계·조사·결정·검토·환경 문서 저장소.
**AI는 이 파일부터 읽는다.** 실제 소스는 아래 제품 저장소가 기준이다.

## 현재 기준 (Current Baseline)

| 구분 | 문서 |
|---|---|
| 협업 규칙 | [AI_COLLABORATION.md](AI_COLLABORATION.md) (v1.3) |
| 설계 | [architecture/DB_CORE_API.md](architecture/DB_CORE_API.md) (ChatGPT v1.2 — v1.3 재설계 승인, 단계별 구현 중) |
| **JuAI Manager 설계** | [architecture/JUAI_MANAGER.md](architecture/JUAI_MANAGER.md) (v1.0, 12/25 착수안 — AI 무인 협업 제어 프로그램) |
| AI 협업 상태 | [worklog/state.yaml](worklog/state.yaml) (판단 기준 파일) |
| 유효한 결정 | [decisions/CURRENT.md](decisions/CURRENT.md) |
| 지금 할 일 | [worklog/CURRENT.md](worklog/CURRENT.md) |
| **운영 방식 (토큰 절약)** | [WORKFLOW_EFFICIENT.md](WORKFLOW_EFFICIENT.md) — 세션 시작 때 읽는 범위, 단계 지시·보고 형식, Claude Code 구현 중심 |
| 개발 환경 | [environment/DEV_ENVIRONMENT_STANDARD.md](environment/DEV_ENVIRONMENT_STANDARD.md) |
| 빌드 환경 | [environment/BUILD_ENVIRONMENT_STANDARD.md](environment/BUILD_ENVIRONMENT_STANDARD.md) |
| PC별 상태 | [environment/PC_A.md](environment/PC_A.md) (기준 PC), [environment/PC_B.md](environment/PC_B.md) |

## 지금 진행 중 (2026-12-25)

1. **JuAI Manager** — 설계 v1.0 확정, 묶음 승인 BND-1 대기 → MVP 구현 → 검증 V1~V12 → 정식 운영
2. **JuProvider C6d** — C6d-1 설계 완료(12/01), C6d-2~4 는 JuAI Manager 운영 후 자동 개발로 진행 (결정 D1~D5 대기)
3. 협업 규칙 v2.0 — ChatGPT 문서화 대기 (Claude 검토 반영)
4. 완료 이력: C6a~C6c, 로컬 DB 템플릿·마이그레이션·안정화(`feature/c6-stabilize` @ `f2e6d91`, 복원 기준) — [worklog/CURRENT.md](worklog/CURRENT.md)

## 제품 저장소

| 저장소 | 내용 |
|---|---|
| [jusamuel-git/juprovider](https://github.com/jusamuel-git/juprovider) | JuProvider (Spring Boot + Vue + WinForms desktop) — 독립 실행 제품 (JU) |
| [jusamuel-git/juproject](https://github.com/jusamuel-git/juproject) | JuProject (ASP.NET Core + React) — 상위 시스템 (SYS) |
| `jusamuel-git/ju-ai-manager` (생성 예정, 비공개) | JuAI Manager (C# .NET 10 콘솔) — AI 협업 무인 실행, JuProvider 제품군 독립 제품 |

## 폴더

| 폴더 | 내용 |
|---|---|
| `architecture/` | 현재 기준 설계 |
| `environment/` | 개발·빌드 환경 기준, PC별 상태 |
| `decisions/` | 사용자 결정 (`CURRENT.md` + 날짜별) |
| `reviews/claude/`, `reviews/chatgpt/` | 조사·검토·설계 요청 원문 (`YYYY-MM-DD_주제.md`) |
| `worklog/` | `CURRENT.md` + 날짜별 작업 기록 |
| `tools/` | 환경 점검·로컬 빌드·CLI 검증 스크립트 |
| `jobs/`, `approvals/`, `history/` | JuAI Manager 작업 정의·승인·이력 (가동 후 생성) |
| `templates/` | 제품 저장소용 `CLAUDE.md` 등 |

## 규칙 요약

- 비밀 값(DB password, JWT secret, Client Key, ConnectionString 비밀번호 등)은 넣지 않는다. 값 대신 `REQUIRED`, `SET/MISSING`, 저장 위치만 적는다.
- 이 저장소는 Claude가 직접 commit/push한다. 제품 저장소의 commit/push는 사용자가 한다.
