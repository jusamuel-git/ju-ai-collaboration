# JuAI Manager 초기 설계안 (v0.1, 2026-12-25, Claude)

목적: 사용자가 며칠~몇 주 확인하지 못해도 개발이 계속되고, 멈추거나 장애가 나면 스스로 재개하는 **독립 제어 프로그램**. 중심 주제: 무인 실행 · 작업 대기열 · 중단 후 재개 · 사용량 제한 · 승인 관리.
입력: ChatGPT 제안(독립 제어 프로그램), [v2 역할 검토 7항목](2026-12-25_collab_v2_review.md), [사용자 부재 의견](2026-12-25_user_absence_opinion.md), 현재 [`state.yaml`](../../worklog/state.yaml).

## 0. 한 줄 요약
PC-B 에서 작업 스케줄러가 30분마다 **JuAI Manager** 를 깨운다. Manager 는 공유 저장소의 작업 대기열을 읽고, 승인·사용량·잠금을 확인한 뒤, 차례인 AI(Codex 또는 Claude Code)를 **화면 없이 한 작업만** 실행하고, 결과를 **AI 가 아닌 프로그램이 검증**한 다음 상태를 기록한다. 사람은 G2 승인과 해결 못 한 위험 문제에만 휴대폰 알림을 받는다.

## 1. 원칙
| # | 원칙 |
|---|---|
| P1 | **상태의 단일 기록자는 Manager.** AI 는 결과 파일만 쓰고 `state.yaml` 상태는 Manager 가 바꾼다 (충돌·임의 진행 방지) |
| P2 | **한 번에 한 작업, 실행자 1명.** 작업마다 별도 worktree |
| P3 | **판정은 프로그램이 한다.** 빌드·테스트 PASS/FAIL, 변경 파일 등급, 근거 칸 유무는 AI 말이 아니라 Manager 가 직접 확인 (값 없으면 FAIL) |
| P4 | **멈춰도 잃지 않는다.** 모든 단계는 저널에 남기고, 재시작 시 저널에서 이어간다 |
| P5 | **막힌 작업 하나가 전체를 세우지 않는다.** 승인·사용량 대기 작업은 건너뛰고 독립 작업을 진행 |
| P6 | **사용자에게 가는 것은 두 종류뿐**: G2(실DB·배포·main·서비스 전환·계정·도구 설치) 승인, AI 둘이 합의 못 한 보안·데이터 손실 문제 |

## 2. 구성
```
 Windows 작업 스케줄러 (30분, 로그온 사용자로 실행)
        │
        ▼
 JuAI Manager (C# .NET 10 콘솔, 1회 실행 후 종료)
   ├─ Lock/Heartbeat ── C:\MyData\JuAI\runtime\manager.lock
   ├─ Journal ───────── C:\MyData\JuAI\runtime\journal.jsonl  (로컬, Git 아님)
   ├─ Queue ─────────── ju-ai-collaboration/worklog/state.yaml + jobs/<id>/job.yaml
   ├─ Approvals ─────── ju-ai-collaboration/approvals/*.yaml  (+ GitHub Issue 알림)
   ├─ Usage ─────────── runtime\usage.json (AI 별 쿨다운·일일 한도)
   ├─ Agents
   │    ├─ ClaudeCodeAgent  (claude 비대화식)
   │    └─ CodexAgent       (codex 비대화식)
   ├─ Verifier ──────── ai_local_build.ps1 실행·요약 파싱, diff 등급 분류, 결과 파일 검사
   └─ Notifier ──────── GitHub Issue 생성/댓글 (휴대폰 GitHub 앱 알림) + 주간 요약
```
- 작업 폴더: `C:\MyData\JuAI\work\<job-id>\` (제품 저장소 worktree). 기존 `workspace\juprovider` 는 사람이 쓰는 작업 트리로 남김.
- 비밀 값(GitHub 토큰 등)은 Windows 자격 증명 관리자에만. 로그·저장소에 안 남김.

## 3. 작업 대기열
### 3.1 작업 정의 `jobs/<id>/job.yaml`
| 항목 | 예 |
|---|---|
| `id`, `title` | `C6d-2`, 서버 보강 |
| `type` | `design` · `review_arch` · `instruct` · `implement` · `review_code` · `verify` · `docs` |
| `agent` | `codex` · `claude_code` · `claude_review`(구현과 분리된 Claude Code 검토 세션) · `manager`(프로그램 자체) |
| `grade` | `auto`(문서·테스트만) · `normal` · `arch` · `risk` · `release` |
| `depends_on` | `[C6d-1]` |
| `instruction` | 지시 문서 경로 |
| `repo`, `base`, `branch` | `juprovider`, `feature/c6-stabilize@f2e6d91`, `feature/c6d-2` |
| `limits` | `max_attempts: 2`, `timeout_min: 90` |
| `requires_approval` | `[UT-2]` 등 G2 승인 ID |
| `outputs` | 결과 문서 경로, `result.json` |

### 3.2 작업 흐름 (일반 기능 예)
```
instruct(Codex) → implement(Claude Code) → verify(Manager: 빌드·테스트·등급) → review_code(Codex)
   → 승인: DONE / 수정 요청: implement 재실행(1회) / 반대 2회째: §6 불일치 규칙
```
아키텍처 등급: `design(Codex)` → `review_arch(claude_review)` → 합의 시 `instruct` 로.

### 3.3 선택 규칙
1. 잠금 확인 → 다른 실행 중이면 종료.
2. `READY` 이고 `depends_on` 모두 `DONE`, 필요한 승인 있음, 해당 AI 가 쿨다운 아님 → 후보.
3. 후보 중 우선순위(`priority`, 다음 `id` 순) 첫 번째 1개 실행. 없으면 종료.

## 4. 무인 실행
| 항목 | 설계 |
|---|---|
| 깨우기 | 작업 스케줄러 30분 간격 + PC 시작 시. "사용자 로그온 시에만" (AI 로그인 정보가 사용자 프로필에 있으므로). PC-B 는 2월 서버 도입 전까지 켜 둠·잠자기 끔 |
| AI 실행 | 각 CLI 를 비대화식으로 실행: 작업 지시 + 역할 + 규칙(`CLAUDE.md`/`AGENTS.md`) + 결과 형식. 실행 디렉터리 = 작업 worktree |
| AI 권한 | Claude Code 권한 설정·Codex 샌드박스로 허용 명령 제한. **Manager 가 worktree 에 pre-push 훅**: main·보호 브랜치 push 거부. 실DB 접속 정보는 AI 환경에 없음(시험 DB 만) |
| 결과 | AI 는 `jobs/<id>/result.json` + 결과 문서 + feature 브랜치 commit 까지. 상태 전환은 Manager |
| 시간 제한 | `timeout_min` 넘으면 프로세스 종료 → 중단 처리(§5) |
| 확인 필요 | 두 CLI 의 비대화식 실행·권한 모드가 실제로 되는지는 설치 후 시험(Phase 1 첫 작업) |

## 5. 중단 후 재개 (장애 복구)
### 5.1 저널 단계
`PICKED → WORKTREE_READY → AGENT_STARTED → AGENT_EXITED(code) → OUTPUT_CHECKED → VERIFIED(PASS/FAIL) → STATE_APPLIED → PUSHED`
- 단계마다 시각·작업·시도 번호·worktree HEAD 를 기록.

### 5.2 재시작 시 판단
| 마지막 단계 | 원인 예 | 처리 |
|---|---|---|
| 잠금 파일 있고 PID 살아 있음 | 정상 실행 중 | 종료 |
| 잠금 있음·PID 없음/하트비트 10분 초과 | 재부팅·정전·강제 종료 | 잠금 회수 → 아래로 |
| `AGENT_STARTED` 뒤 기록 없음 | AI 실행 중 중단 | worktree 의 미커밋 변경은 `wip/<id>-<시도>` 브랜치로 **보존**(삭제 안 함) → 같은 작업 재시도(이전 로그 요약 첨부, "이어서" 지시). 시도 횟수 증가 |
| `AGENT_EXITED` ~ `VERIFIED` | 검증 중 중단 | 검증만 다시 (AI 재실행 안 함) |
| `VERIFIED` ~ `STATE_APPLIED` | 상태 기록 전 중단 | 상태 기록만 다시 (멱등) |
| `STATE_APPLIED` 뒤 push 실패 | 네트워크 | push 재시도 (다음 깨움 때) |
| `max_attempts` 초과 | 반복 실패 | `BLOCKED` + 원인 요약, 독립 작업은 계속 |

### 5.3 그 밖의 장애
| 장애 | 처리 |
|---|---|
| 인터넷 끊김 | 깨움마다 연결 확인, 안 되면 아무것도 하지 않고 종료 |
| 공유 저장소 pull 충돌 | 사람이 직접 고친 것으로 보고 Manager 는 그 깨움을 쉼 + 알림 |
| AI 로그인 만료 | 해당 AI `NEEDS_USER`(재로그인) 알림, 다른 AI 작업 계속 |
| 디스크 부족 | 오래된 DONE worktree 정리(브랜치는 원격에 있으므로 안전), 그래도 부족하면 중단·알림 |
| 8081 등 개발 서버 필요 | 작업 전 health 확인, 꺼져 있으면 기존 스크립트로 기동 |

## 6. v2.0 검토 7항목 반영 (12/25 수정 포함)
| # | 항목 | Manager 에서의 구현 |
|---|---|---|
| 1 | 등급 지정·자동 상향 | 지시 작성자가 `grade` 를 적고, **Manager 가 diff 로 자동 상향**: DB 마이그레이션·스키마, API 계약(`*Contracts*`, 컨트롤러), 인증·보안 설정, 삭제 SQL, 비밀 값 패턴, 배포 파일(Jenkinsfile·setenv) → `risk`/`release`. 하향은 G2·보안 등급만 사용자, 나머지는 Codex(ChatGPT 쪽) 결정 + 기록 |
| 2 | 근거 필수 | `result.json` 스키마: `commit`, `files[]`, `commands[]`, `logs[]`, `unverified[]`, `verdict`. 빈 칸이면 Manager 가 결과 거부 → 재시도 |
| 3 | 재실행 검증 | 구현 뒤 **Manager 가 직접 빌드 5종·테스트 실행**(AI 아님). 요약표 파싱, 값 없으면 FAIL. Codex 코드 검토에 이 결과를 첨부 |
| 4 | 불일치 | 반박 1회. 2회째 불일치: `risk`/`release`·G2 → 사용자. 그 외 → Codex(ChatGPT 쪽) 결정, Claude 반대 의견은 결정 기록에 남김. 시간 경과 자동 진행 없음(불일치 건만) |
| 5 | 브라우저 AI 는 안 깨어남 | 자동 고리 안의 검토자는 CLI 세션: 설계 쪽 = Codex, 독립 검토 = `claude_review`(새 Claude Code 세션, 검토 전용 지시·읽기 위주 권한). 브라우저 ChatGPT·Claude 는 사용자와의 대화용 |
| 6 | 실행자 1명 | 전역 잠금 + 작업별 worktree + `current.owner` |
| 7 | 자동 처리 범위 | `auto` 등급은 `.md` 와 테스트 파일만 바뀐 경우로 Manager 가 diff 로 확인. 스크립트·설정·빌드 파일이 섞이면 `normal` |

## 7. 사용량 제한
| 항목 | 설계 |
|---|---|
| 일일 한도 | AI 별 `runs_per_day`, `minutes_per_day` (초기값: Claude Code 6회/300분, Codex 6회/300분 — 운영하며 조정) |
| 작업 크기 | 작업 하나는 90분 이내로 쪼갬 (긴 세션은 맥락·사용량 모두 불리) |
| 한도 초과 감지 | CLI 종료 코드·출력의 사용량 제한 문구 → 해당 AI `COOLDOWN` (재개 시각이 나오면 그 시각, 없으면 1h→2h→4h 증가). 실패 시도로 세지 않음 |
| 대체 | 쿨다운 중에는 다른 AI 의 작업만 진행 (P5) |
| 기록 | 실행마다 시작·종료·소요·종료 사유를 `usage.json`·저널에. CLI 가 사용량을 보여 주면 함께 저장 |
| 비용 안전 | API 키 과금 방식은 쓰지 않음(구독 로그인만). 쓰게 되면 월 상한 별도 승인 |

## 8. 승인 관리
| 항목 | 설계 |
|---|---|
| 승인 종류 | `G2`(되돌릴 수 없음), `RISK`(합의 못 한 보안·데이터 손실), `RELOGIN`(AI 재로그인) |
| 미리 묶음 승인 | `approvals/2026-12_bundle.yaml`: 범위·만료일. 예: 시험 DB `juprovider_test` 생성·시험 계정 4종·Codex CLI 설치·PC-B 공유 저장소 clone. 범위 안이면 다시 묻지 않음 |
| 요청 | 필요한 작업이 승인 없이 막히면 Manager 가 `approvals/<id>.yaml`(요청) + **GitHub Issue**(라벨 `approval`) 생성 → 휴대폰 GitHub 앱 알림 |
| 응답 | 사용자가 Issue 에 `/approve` 또는 `/reject 이유` 댓글 (휴대폰 가능). Manager 가 확인해 기록하고 Issue 닫음 |
| 시간 경과 | G2·RISK 는 **절대 시간 경과로 진행 안 함**. 대기 중에도 다른 작업 진행 |
| 감사 | 누가·언제·무엇을 승인했는지 `approvals/` 에 남김 |
- GitHub CLI 와 토큰이 필요(현재 미설치) — 묶음 승인 대상.

## 9. 사용자에게 보이는 것
- 평소: 아무 알림 없음. 주 1회 요약 Issue (진행 작업·결과·기본값 진행 건·막힌 건).
- 필요할 때만: 승인 요청 Issue, 재로그인 요청, BLOCKED 요약.
- 돌아왔을 때: `worklog/CURRENT.md` 맨 위 요약 + Issue 목록.

## 10. 단계별 만들기
| 단계 | 내용 | 완료 기준 |
|---|---|---|
| Phase 0 (선행) | 묶음 승인, Codex CLI·GitHub CLI 설치, PC-B 공유 저장소 clone, 두 CLI 비대화식 실행 시험 | 두 CLI 가 시험 작업 1개를 화면 없이 끝냄 |
| Phase 1 (MVP) | 잠금·저널·재개, 대기열 1개씩, ClaudeCodeAgent, Verifier(빌드·등급·근거), 파일 승인, 작업 스케줄러 등록 | 일부러 중간에 끈 작업이 다음 깨움에 이어서 끝남, main push 차단 확인 |
| Phase 2 | CodexAgent, 검토 고리(instruct→implement→verify→review), 불일치 규칙, 사용량 쿨다운 | C6d-2 를 사람 개입 없이 DONE |
| Phase 3 | GitHub Issue 승인·알림, 주간 요약, 오래된 worktree 정리 | 휴대폰으로 승인 1건 처리 |
| 이후 | 서버 이전(2월), 병렬 작업 검토 | — |
- 첫 실사용 대상: C6d-2~4 (D1~D5 결정 후).

## 11. 누가 만드나 (제안)
- **AI 가 만들고 사용자는 설계 승인과 묶음 승인만** (권장). 사용자가 직접 만들면 다시 사용자 시간이 병목.
- Manager 자체 개발은 제품과 분리된 저장소라 제품 위험이 없어 첫 시범으로 적합. Phase 1 은 지금 방식(브라우저·데스크톱)으로 만들고, Phase 2 부터 Manager 가 자기 다음 단계를 진행.
- 기술: **C# .NET 10 콘솔** — PC-B 에 이미 있음, 사용자 주력 언어, 테스트 가능. PowerShell 은 빠르지만 저널·재개·테스트가 약함 (11/24 별칭 충돌 같은 실수 재발 위험).
- 저장소: 새 비공개 저장소 `jusamuel-git/ju-ai-manager` (제품·공유 저장소와 분리).

## 12. 위험
| 위험 | 대응 |
|---|---|
| AI 가 규칙을 어기는 명령 실행 | CLI 권한 제한 + pre-push 훅 + 실DB 정보 미제공 + diff 등급 검사 |
| 잘못된 결과가 연쇄 진행 | 프로그램 검증(빌드·근거) 통과해야 다음 작업, 실패 2회면 BLOCKED |
| Manager 자체 버그 | Manager 는 작게(상태 전환·실행·검증만), 단위 테스트, 저널로 사후 추적 |
| PC 꺼짐·로그아웃 | 2월 전까지 PC-B 상시 켜기, 재부팅 시 자동 로그온은 보안상 비권장 → 재부팅 후 사용자 로그온 시 재개 |
| 사용량 소진 | 쿨다운·일일 한도·작업 쪼개기 |

## 오늘 결론 낼 것 (권장안)
| # | 결정 | 권장 |
|---|---|---|
| M1 | 만드는 주체 | AI 가 개발, 사용자는 설계·묶음 승인만 |
| M2 | 기술 | C# .NET 10 콘솔 + Windows 작업 스케줄러 |
| M3 | 저장소 | 새 비공개 저장소 `ju-ai-manager` |
| M4 | 승인·알림 통로 | GitHub Issue + 휴대폰 GitHub 앱 (GitHub CLI·토큰 필요) |
| M5 | 묶음 승인(Phase 0) | 시험 DB·시험 계정 4종, Codex CLI·GitHub CLI 설치, PC-B 공유 저장소 clone, 저장소 `ju-ai-manager` 생성 |
| M6 | 운영 조건 | 2월까지 PC-B 켜 두기·잠자기 끄기, 로그온 상태 유지 |
| M7 | 상태 기록 | `state.yaml` 단일 기록자 = Manager (그 전까지는 지금처럼 AI 가 직접 기록) |
