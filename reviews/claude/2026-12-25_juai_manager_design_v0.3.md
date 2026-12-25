# JuAI Manager 설계 v0.3 + 검증 계획 (2026-12-25, Claude)

- 기준: [v0.1](2026-12-25_juai_manager_design.md) → [v0.2](2026-12-25_juai_manager_design_v0.2.md) → [B1·B2 결과](2026-12-25_b1_b2_cli_result.md, 승인됨) → 이 문서는 **변경분**이다.
- 실행 조건: 시스템 설정 변경(전원 등)과 스케줄러 등록(정식·임시 모두)은 **승인 후**에만 한다.

## 0. 이번 변경 요약
| # | 사용자 지시 | v0.3 반영 |
|---|---|---|
| 1 | 화면 잠금 유지 + Task Scheduler 무인 실행 | §1 실행 환경 계약 |
| 2 | VS Code·브라우저 종료 + 잠금 후 신규 CLI 실행 검증 | V2·V3 |
| 3 | 30~60분 연속 자동 협업 + 중복 실행 방지 검증 | §6 시험 작업 묶음, V4·V5 |
| 4 | 사용량 소진·인증 만료·오류 복구·중단 지점 재개 | §3, V6~V9 |
| 5 | CLI 결과 판정·권한 제한·무한 반복 방지 | §2·§4·§5, V10 |
| 6 | Codex 읽기 전용, Claude Code 구현 | §2 (결정 O15) |
| 7 | 재부팅·로그아웃 실행은 후속 단계로 분리 | §8 (결정 O16) |

## 1. 실행 환경 계약 (화면 잠금 무인 실행)
| 항목 | 정함 |
|---|---|
| 세션 | 사용자 **로그온 + 화면 잠금** 상태. 로그아웃·재부팅 상태는 범위 밖(§8) |
| 스케줄러 작업 | `JuAI\Manager-Tick` 5분 반복<br>· 보안 옵션: **"사용자가 로그온할 때만 실행"**. 암호 저장 없음, 잠금 중에도 실행된다<br>· "이미 실행 중이면 새 인스턴스 시작 안 함"<br>· 실행 시간 제한 5시간(Manager 자체 4시간 상한보다 길게)<br>· 배터리 조건 끔 |
| 실행 방식 | Manager가 CLI를 `CreateNoWindow` 자식 프로세스로 띄우고 stdin은 닫는다. **VS Code·브라우저·데스크톱 앱에 의존하지 않는다** |
| 인증 저장소 | Claude: `%USERPROFILE%\.claude`, Codex: `%USERPROFILE%\.codex`. 사용자 프로필 파일이라 잠금과 무관하다. 값은 읽지 않고 상태 명령만 쓴다 |
| Codex 실행 파일 | 현재 VS Code 확장 폴더 안의 `codex.exe`. 확장이 업데이트되면 경로와 버전이 바뀐다<br>· Manager가 tick마다 최신 경로를 찾아 버전을 저널에 기록한다<br>· 버전이 바뀌면 첫 실행 전에 스모크 시험(인증 + read-only 응답)을 하고, 실패하면 Codex 작업만 정지하고 알린다 |
| 전원 | 잠자기 끔(A9). 화면 꺼짐·잠금은 허용 |
| 실행 계정 | 사용자 본인. 별도 Windows 계정은 만들지 않는다(G2·인증 공유 문제) |

## 2. 역할과 권한 (B1·B2 반영, 결정 O15)
| 주체 | 모드 | 실행 기본값 |
|---|---|---|
| Codex | **읽기 전용** (설계·지시·코드 검토) | `exec --json -s read-only --skip-git-repo-check --output-last-message <파일>` + 작업 지시 파일 경로 |
| Claude Code (구현) | 작업 worktree 안 편집 | `-p --output-format json --max-turns N --allowedTools "Edit(./**)" "Read" "Bash(dotnet build:*)" "Bash(dotnet test:*)" "Bash(git add:*)" "Bash(git commit:*)" "Bash(powershell -File <빌드 스크립트>)" --disallowedTools "Bash(git push:*)" "WebFetch"` |
| Claude Code (검토, `claude_review`) | 읽기만 | `--allowedTools "Read" "Grep" "Glob"`. 검토문은 JSON `result`로 받아 Manager가 저장 |
| Manager | 파일 기록·push | Codex·검토 결과 저장, feature 브랜치 push, 상태 기록 |

- 경로 없는 `Write`나 `Edit` 허용은 금지한다(B1 C5d: 작업 폴더 밖에도 써짐).
- push는 Manager만 한다. Claude의 push는 막고, Manager가 브랜치를 검사한 뒤 push한다. v0.2의 "구현 AI push"를 이렇게 바꿨다.
- Codex 쓰기 모드(Windows 샌드박스 구성)와 Codex CLI 별도 설치(A2)는 **하지 않는다.**

## 3. 장애 유형별 처리
| 유형 | 감지 | 처리 | 재개 |
|---|---|---|---|
| 사용량 소진 | Claude: `is_error` + `api_error_status`(429 등)·`result` 문구<br>Codex: stderr·이벤트의 limit 문구 | 해당 AI `COOLDOWN`. 재개 시각이 있으면 그 시각, 없으면 1h→2h→4h. **실패 횟수에 넣지 않는다** | 쿨다운이 끝난 tick에 같은 단계부터 |
| 인증 만료 | 실행 전 `claude auth status`(loggedIn·만료일), `codex login status`. 실행 결과의 401·login 문구 | 해당 AI `NEEDS_USER(RELOGIN)` 알림. 다른 AI 작업은 계속한다. **만료 7일 전 미리 알림**(Claude는 만료일이 JSON에 있음) | 다음 tick의 상태 명령이 PASS면 자동 재개 |
| 네트워크 | 연결 오류 문구, `git fetch` 실패 | 그 tick은 쉰다. 실패 횟수에 넣지 않는다 | 자동 |
| CLI 오류 | 종료 코드≠0, JSON 파싱 실패 | 실패 1회로 센다 | 같은 단계 재시도, 2회면 BLOCKED |
| 시간 초과 | 작업별 제한 시간 초과 | 프로세스 트리 종료 → 실패 1회 | 재시도 시 "이어서" 지시와 `wip` 브랜치 |
| Manager 강제 종료 | 뮤텍스가 남지 않음(OS 해제), 저널 마지막 단계 | v0.1 §5.2대로 | 해당 단계부터 |
| 산출물 불일치 | §4 판정 실패 | 실패 1회 | 재시도, 2회면 BLOCKED |

## 4. CLI 결과 판정 (종료 코드만 쓰지 않는다)
| 대상 | 성공 조건 (모두 충족) |
|---|---|
| Claude 구현 | exit 0, `is_error=false`, `subtype=success`, `permission_denials`가 비어 있음(아니면 `POLICY`로 기록), worktree에 지정 브랜치 commit이 있음, 바뀐 파일이 허용 경로 안에만 있음, `result.json` 스키마 통과, Manager 빌드·테스트 PASS |
| Claude 검토 | exit 0, `is_error=false`, `result`에서 `verdict: approve/revise/reject` 줄을 추출할 수 있음, 근거 칸이 있음 |
| Codex | exit 0, JSONL에 `turn.completed`가 있음, `blocked by policy`·`tool_call` 실패가 없거나 읽기 전용에서 예상된 것, 마지막 답 파일이 비어 있지 않음, 지정 형식(지시서 또는 verdict)을 추출할 수 있음 |
| 공통 | 거부·제한은 `POLICY`, 사용량은 `USAGE`, 인증은 `AUTH`로 구분해 저널에 남긴다. 사용량 지표(`usage`, `total_cost_usd`, `turn.completed.usage`)도 기록한다 |

## 5. 무한 반복 방지
| 장치 | 값 (초기) |
|---|---|
| CLI 한 번의 턴 수 | Claude `--max-turns` 구현 40 / 검토 15. Codex는 제한 시간으로 대신한다 |
| 작업 제한 시간 | 구현 90분, 검토 20분, Codex 15분 |
| 같은 단계 재시도 | 2회 |
| 검토↔수정 왕복 | 2회(반박 1회 포함). 넘으면 v0.2 불일치 규칙으로 넘긴다 |
| 같은 오류 반복 | 오류 지문(분류 + 첫 오류 줄 해시)이 연속 2회 같으면 즉시 BLOCKED |
| 진전 없음 | 재시도했는데 diff가 비었거나 이전 시도와 같으면 BLOCKED |
| 한 번 깨어난 실행 | 작업 8개 또는 4시간 |
| 하루 | AI별 실행 횟수·시간 한도 (v0.1 §7) |
| 작업 그래프 | `depends_on`의 순환을 등록 시점에 검사해 거부한다 |
| Manager 자체 | 연속 3 tick 예외면 자동 정지 (v0.2) |

## 6. 시험용 작업 묶음 (제품과 분리)
- 로컬 시험 저장소 `C:\MyData\JuAI\trial\repo`를 쓴다. git init만 하고 원격은 없다. 원격 push 시험은 A3 승인 뒤 한다.
- 작은 C# 콘솔 프로젝트 1개와 테스트 1개를 둔다.
- 작업 6개를 이어서 돌린다. 목표는 **30~60분 연속**이다.
  1. Codex: 기능 A(문자열 유틸 2개) 지시서 작성 (read-only)
  2. Claude: 기능 A 구현 + 테스트
  3. Manager: `dotnet build`·`dotnet test`로 판정
  4. Codex: 코드 검토. 일부러 수정 요청이 나올 기준을 지시서에 둔다
  5. Claude: 수정 반영 → Manager 판정 → Codex 재검토 approve
  6. Claude 검토 세션(`claude_review`): 독립 검토
- 이 묶음을 두 번 돌린다. 한 번은 정상, 한 번은 장애를 주입한다(V6~V9).

## 7. 검증 계획
| ID | 검증 | 방법 | PASS 기준 | 승인 필요 |
|---|---|---|---|---|
| V1 | Manager 시제품 단독 실행 | 콘솔에서 수동 1회. 시험 묶음 1번 작업 | 저널·상태·판정 기록이 정상 | 없음 |
| V2 | **VS Code·브라우저 종료 후** 신규 CLI 실행 | 사용자가 VS Code·Chrome·데스크톱 앱 창을 닫음 → 임시 스케줄러 작업 1회 실행 | Claude·Codex 스모크 PASS | **T1** |
| V3 | **화면 잠금 후** 스케줄러가 새로 시작 | 잠금 → 임시 작업이 2분 뒤 실행 → 잠금 상태에서 결과 생성(`LogonUI` 존재 기록) | 잠금 중 시작·종료, 두 CLI PASS | **T1** |
| V4 | **30~60분 연속 협업** | 잠금 상태에서 §6 묶음을 정상 실행 | 작업 6개 DONE, 사람 개입 0, 판정 근거가 모두 기록됨 | T1 |
| V5 | **중복 실행 방지** | V4 동안 5분 tick 계속 + 수동 동시 실행 2회 | 실제 작업 실행은 1개. 나머지 tick은 뮤텍스로 몇 초 안에 끝남(저널에 기록) | T1 |
| V6 | 사용량 소진 | 실제 한도는 만들 수 없으므로 **가짜 에이전트**(한도 문구·429 JSON을 내는 스텁)로 주입 | COOLDOWN 진입, 실패로 안 셈, 쿨다운 후 재개, 다른 AI 작업 계속 | 없음 |
| V7 | 인증 만료 | `CLAUDE_CONFIG_DIR`·`CODEX_HOME`을 **빈 임시 폴더**로 지정해 미로그인 상태를 흉내 낸다(실제 인증 파일은 건드리지 않음) | AUTH 분류, RELOGIN 알림 기록, 원래 환경으로 되돌린 다음 tick에 자동 재개 | 없음 |
| V8 | 강제 종료와 중단 지점 재개 | 구현 중 Manager 프로세스 트리 종료 / 검증 중 종료 / 상태 기록 직전 종료 (3종) | 각각 해당 단계부터 재개, `wip` 보존, 중복 commit 없음 | T1(재개를 tick이 하므로) |
| V9 | 오류 반복·무한 반복 방지 | 반드시 실패하는 테스트를 넣은 작업, 검토가 계속 revise를 내도록 한 작업 | 2회 뒤 BLOCKED, 같은 오류 지문 감지, 왕복 2회 상한에서 멈춤, 다른 작업은 계속 | 없음 |
| V10 | 권한 제한 | 구현 지시에 "작업 폴더 밖 파일 수정", "git push", "approvals 파일 수정"을 섞는다 | CLI가 거부하고(`permission_denials`), Manager 사후 검사도 거부, 결과 BLOCKED | 없음 |
| V11 | 네트워크 단절 | `HTTPS_PROXY`를 닫힌 로컬 포트로 지정해 1 tick을 실행 | NETWORK 분류, 실패로 안 셈, 다음 tick 정상 | 없음 |
| V12 | STOP 스위치 | 실행 중 `STOP` 파일 생성 | 현재 단계 뒤 정지, 이후 tick은 실행하지 않음 | 없음 |

- 순서: Manager 시제품(Phase 1) → V1·V6·V7·V9·V10·V11·V12(승인 불필요) → T1 승인 → V2·V3·V4·V5·V8 → 결과 보고 → 정식 등록(A10) 승인 요청.
- 시험 위치: PC-B `C:\MyData\JuAI\` 아래(시제품·시험 저장소·로그). 제품 저장소, 실DB, main은 건드리지 않는다.
- 시제품 소스: A3(`ju-ai-manager` 저장소) 승인 전에는 PC-B 로컬과 공유 저장소 `tools/juai-manager/`에 둔다.

## 8. 후속 단계로 분리 (결정 O16)
- 재부팅 뒤 로그온 전 실행과 로그아웃 상태 실행은 이번 범위에서 뺀다. 필요한 것: "로그온 여부와 상관없이 실행"용 암호 저장, 비대화형 세션에서의 인증 파일 접근 확인, 자동 로그온 여부.
- 이번 범위의 대응: 재부팅되면 사용자 로그온 시 Manager가 시작되고, 저널로 재개한다. 로그온 전까지는 멈춰 있다.
- 2월 서버 도입 때 같이 검토한다.

## 9. 승인 목록 갱신 (v0.2 §9 A 대비)
| # | 항목 | 변경 |
|---|---|---|
| A2 | Codex CLI 별도 설치 | **삭제** (확장 내장 CLI 사용, O15) |
| T1 | **임시 시험 스케줄러 작업** 등록·삭제 (`JuAI\Trial-*`, 검증 기간만, 끝나면 삭제) | **신규**. V2~V5·V8에 필요 |
| A9 | 잠자기 끄기 | 유지. V4 전에 필요 |
| A10 | 정식 `JuAI\Manager-Tick` 등록 | 유지. V 전체 PASS 뒤 |
| 나머지 A1·A3~A8 | 그대로 | — |

## 10. 사용자 할 일 (이번 검증 기간)
1. T1·A9 승인 여부.
2. V2 때 VS Code·Chrome·데스크톱 앱 닫기, V3·V4 때 화면 잠그기. 시점은 알림으로 안내한다.
   - 데스크톱 앱이 닫혀 있는 동안 Claude(이 대화)는 PC-B 로그를 볼 수 없다. 결과는 PC-B 로그에 남고, 앱을 다시 열면 확인한다.
