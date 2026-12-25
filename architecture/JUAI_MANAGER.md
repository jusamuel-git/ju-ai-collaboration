# JuAI Manager 설계 v1.0 (개발 착수안, 2026-12-25)

- 상태: **기준 설계**. 앞선 문서는 이력이다: [v0.1](../reviews/claude/2026-12-25_juai_manager_design.md) · [v0.2](../reviews/claude/2026-12-25_juai_manager_design_v0.2.md) · [B1·B2 결과](../reviews/claude/2026-12-25_b1_b2_cli_result.md) · [v0.3](../reviews/claude/2026-12-25_juai_manager_design_v0.3.md). 이 문서와 다르면 이 문서를 따른다.
- 작성: Claude. 사용자가 착수를 지시했다(12/25 12:05). ChatGPT 검토 항목(v0.2·v0.3)을 반영했다.
- 결정: O15~O21 ([decisions/CURRENT.md](../decisions/CURRENT.md)).
- **구현 보정 (12/25, 구현 기준 = 이 문서 + 비공개 저장소 `ju-ai-manager/docs/DESIGN_NOTES.md`)**:
  - D1 공유 저장소가 **공개**라서 운영 데이터(`jobs/`·`approvals/`·`history/`·알림·검토 묶음)는 **비공개 `ju-ai-manager`의 `ops` 브랜치**에 둔다. 아래 §7의 경로는 ops 기준으로 읽는다.
  - D2 설정은 YAML 대신 JSON으로 하고, 외부 패키지 없이 자체 시험 실행기를 쓴다.
  - D3 중복 실행은 뮤텍스 대신 배타 잠금 파일로 막는다.
  - D5 Claude는 편집만 하고 commit·push는 Manager만 한다.
  - D7 스케줄러는 `conhost --headless`로 실행한다.
  - D8 검토 의견이 2회째 불일치하면 MVP에서는 사용자에게 알린다.

## 1. 목적과 범위
- 목적: 사용자가 며칠~몇 주 확인하지 못해도 AI 협업 개발이 계속되고, 멈추거나 장애가 나면 스스로 재개하게 한다. 사용자가 할 일은 G2 승인과 해결되지 않은 위험 문제뿐이다.
- 제품 위치: **ASDP JuProvider 제품군의 독립 실행 제품**(O17). 별도 저장소·별도 배포이고, JuProvider 런타임에 의존하지 않는다. 같은 .NET 10 빌드 환경과 코딩 규칙을 쓴다.

| 범위 | 내용 |
|---|---|
| 이번 (MVP) | PC-B 1대, 로그온 + 화면 잠금 상태 무인 실행, Claude Code(구현)·Codex(읽기 전용) 연동, 대기열·재개·사용량·승인·판정·알림, 프로젝트 설정 1개(juprovider) |
| 후속 (O18·O16) | 웹 UI, 다중 서버·다중 PC, 상용 제품화, 재부팅·로그아웃 상태 실행, GitHub Issue 댓글 승인(해시 검증) |

## 2. 전체 구조
```
Windows 작업 스케줄러 (5분, 로그온 사용자로 실행, 중복 인스턴스 금지)
  └─ juai.exe tick
       ├─ 잠금(뮤텍스) · STOP 점검 · git fetch(공유 저장소)
       ├─ 복구: 로컬 저널 ↔ 원격 상태 대조
       ├─ 대기열: 후보 선택 (의존·승인·쿨다운·lease)
       ├─ 실행 루프 (작업 8개 / 4시간까지 연속)
       │    worktree 준비 → IAgent.Run → 판정(Verify) → 상태·이력 기록 → push
       └─ 알림 (필요할 때만)
```
- 사람이 쓰는 작업 트리(`workspace\juprovider` 등)는 건드리지 않는다. Manager 작업 폴더는 `C:\MyData\JuAI\`이다.
```
C:\MyData\JuAI\
  manager\      실행 파일
  collab\       공유 저장소 clone
  work\<job>\   작업별 worktree
  runtime\      저널·사용량·잠금 (Git 아님)
  logs\         CLI 원본 로그 (Git 아님)
```

## 3. 저장소와 모듈 구조 (`jusamuel-git/ju-ai-manager`, 비공개)
```
ju-ai-manager/
  JuAI.sln
  src/
    JuAI.Cli/                  진입점: tick · run <job> · status · check-agents · validate-config
    JuAI.Core/                 도메인: Job·Stage·Status 상태 기계, Grade, Outcome, 오류 지문, 반복 상한
    JuAI.Config/               프로젝트 설정 읽기·검증 (§4)
    JuAI.State/                state.yaml·job.yaml·history 읽기/쓰기, lease, 원격 비교 push, 로컬 저널
    JuAI.Agents.Abstractions/  IAgent, AgentRequest/Result, 권한 프로필 (§5)
    JuAI.Agents.ClaudeCode/    claude -p JSON 어댑터
    JuAI.Agents.Codex/         codex exec JSONL 어댑터 (read-only 고정)
    JuAI.Agents.Fake/          시험용 가짜 에이전트 (사용량·인증·오류 주입)
    JuAI.Verify/               빌드 스크립트 실행·요약 파싱, diff 등급, 근거 검사, 권한 사후 검사
    JuAI.Approvals/            승인 요청·묶음·해시·소모·이력 (§7)
    JuAI.Notify/               알림 (파일 → GitHub Issue)
    JuAI.Platform.Windows/     뮤텍스, 프로세스 트리 종료, 잠금 감지, 스케줄러 등록 스크립트 생성
  tests/
    JuAI.Core.Tests/  JuAI.State.Tests/  JuAI.Verify.Tests/  JuAI.Approvals.Tests/  JuAI.Integration.Tests/ (Fake 에이전트)
  projects/
    juprovider.yaml.example    프로젝트 설정 예 (비밀 값 없음)
  scripts/
    register-trial-task.ps1    T1용 (승인 후에만 실행)
    register-tick-task.ps1     A10용 (승인 후에만 실행)
  docs/
    README.md  OPERATIONS.md (운영·STOP·복구 절차)
```
- 의존성: .NET 10 BCL, YamlDotNet(YAML), xUnit(테스트). 그 밖의 외부 패키지는 추가할 때 기록한다.
- 배포: `dotnet publish -c Release -r win-x64 --self-contained false`로 만들어 `C:\MyData\JuAI\manager\`에 복사한다(사용자 프로그램 폴더라 시스템 설치가 아니다).
- 품질 기준: 빌드 경고 0. Core·State·Verify·Approvals는 단위 테스트, 통합 시험은 Fake 에이전트로 한다.

## 4. 프로젝트별 설정 (`projects/<name>.yaml`)
Manager 하나가 여러 프로젝트를 다룰 수 있게 프로젝트 정보를 코드 밖으로 뺀다. MVP는 juprovider 1개다.
```yaml
project: juprovider
shared_repo: { path: C:\MyData\JuAI\collab, state: worklog/state.yaml, jobs: jobs/, approvals: approvals/, history: history/ }
repos:
  juprovider: { url: https://github.com/jusamuel-git/juprovider.git, protected: [main], branch_prefix: feature/ }
worktree_root: C:\MyData\JuAI\work
build:
  command: powershell -File C:\MyData\MyDev\workspace\ai_local_build.ps1
  summary_parser: ai_local_build_v1        # 요약표 5종 PASS/FAIL
  timeout_min: 40
grade_rules:                                # 바뀐 파일 → 자동 상향 (하향은 §6)
  - { match: "**/db/migration/**", grade: risk }
  - { match: "**/*Contract*,**/controller/**", grade: arch }
  - { match: "**/security/**,**/auth/**", grade: risk }
  - { match: "Jenkinsfile,**/setenv*", grade: release }
  - { match: "**/*.md,**/*Tests*/**,**/test/**", grade: auto, only_if_all: true }
forbidden_paths: ["approvals/**", "worklog/state.yaml", "decisions/**", "**/application-prod*"]
agents:
  implement: claude_code
  instruct: codex
  review_code: codex
  review_independent: claude_review
limits: { job_minutes: 90, review_minutes: 20, codex_minutes: 15, run_jobs: 8, run_hours: 4 }
usage: { claude_code: { runs_per_day: 12, minutes_per_day: 360 }, codex: { runs_per_day: 20, minutes_per_day: 240 } }
notify: { kind: github_issue, repo: jusamuel-git/ju-ai-collaboration, fallback: file }
```
- 비밀 값은 넣지 않는다. 토큰은 Windows 자격 증명 관리자의 대상 이름만 적는다(예: `credential: JuAI/manager-token`).
- `juai validate-config`로 경로·패턴·순환 의존·금지 경로를 검사한다.

## 5. AI 확장 인터페이스
```csharp
public interface IAgent
{
    string Id { get; }                              // "claude_code", "codex", "claude_review", "fake"
    AgentCapabilities Capabilities { get; }         // CanWrite, OutputFormat(Json|Jsonl), SupportsMaxTurns
    Task<AgentHealth> CheckAsync(CancellationToken ct);              // 버전·인증·만료일
    Task<AgentResult> RunAsync(AgentRequest request, CancellationToken ct);
}
public sealed record AgentRequest(
    JobId Job, AgentRole Role,            // Design | Instruct | Implement | ReviewCode | ReviewIndependent
    string WorkDir, string PromptFile,    // 지시 원문은 파일로 전달 (길이·인코딩 문제 회피)
    PermissionProfile Permissions,        // §6 프로필 이름 → 어댑터가 CLI 옵션으로 변환
    TimeSpan Timeout, int? MaxTurns, ResumeContext? Resume);
public sealed record AgentResult(
    AgentOutcome Outcome,                 // Success | Failed | Policy | Usage | Auth | Network | Timeout
    int? ExitCode, string Text, AgentUsage Usage,
    IReadOnlyList<string> Denials, DateTimeOffset? CooldownUntil,
    string RawLogPath, string ErrorFingerprint);
```
- 새 AI를 추가하려면 어댑터 1개(`JuAI.Agents.<Name>`)를 만들고, 설정 `agents:`에 역할을 매핑하면 된다. Manager 핵심 코드는 바꾸지 않는다.
- 어댑터 책임: CLI 경로 찾기(Codex는 VS Code 확장 폴더 최신본), 옵션 조립, stdin 닫기, 창 없이 실행, 출력 파싱, Outcome 분류(B1·B2 결과 기준). **종료 코드만으로 성공을 판정하지 않는다.**
- 버전 변화 감지: tick마다 `CheckAsync`로 버전을 기록하고, 바뀌면 스모크 시험 후 사용한다.

## 6. 권한 격리
| 층 | 장치 |
|---|---|
| L1 역할 고정 (O15) | Codex는 `-s read-only`만 쓴다. 쓰기는 Claude Code 구현 역할뿐이다 |
| L2 CLI 권한 프로필 | `implement`: `Edit(./**)`, `Read`, 빌드·테스트·`git add/commit` Bash, push·WebFetch 금지<br>`review`: `Read`·`Grep`·`Glob`만<br>경로 없는 `Write`·`Edit`는 금지 (B1 C5d) |
| L3 작업 폴더 격리 | 작업마다 worktree를 만들고 CLI 작업 디렉터리를 그 안으로 한정한다. 사람 작업 트리는 쓰지 않는다 |
| L4 사후 검사 | 바뀐 파일이 `forbidden_paths`에 걸리거나, 지정 브랜치 밖이거나, 비밀 값 패턴이 있으면 결과를 거부하고 BLOCKED |
| L5 push 독점 | push는 Manager만 한다. 브랜치 이름이 작업 정의와 같은지 확인하고, `--force`는 쓰지 않는다 |
| L6 GitHub 규칙 | 제품 저장소 main: PR 필수, force push·삭제 금지 (A5) |
| L7 토큰 분리 | Manager 토큰만 PC-B에 둔다(AI CLI 환경 변수에는 넣지 않음). 실DB 접속 정보는 Manager·AI 어디에도 두지 않는다. 시험 DB 계정만 쓴다 |
| L8 등급 | diff로 자동 상향만 한다. 하향은 G2·보안 등급이면 사용자, 그 밖은 ChatGPT 쪽(Codex) 결정 + 기록 |

## 7. 상태·승인 이력 관리
| 파일 (공유 저장소) | 쓰는 쪽 | 성격 |
|---|---|---|
| `worklog/state.yaml` | Manager 가동 후에는 **Manager만** (그 전에는 AI) | 현재 상태 스냅샷. 스키마 v1(아래) |
| `jobs/<id>/job.yaml` | ChatGPT·Codex(지시), 사용자 | 작업 정의 |
| `jobs/<id>/result.json`, `run-<n>.md` | Manager | 판정 근거: commit, files, commands, logs, unverified, verdict |
| `approvals/requests/<APR-n>.yaml` | Manager | 승인 요청 (action, target, detail, request_sha, expires) |
| `approvals/bundles/<BND-n>.yaml` | Manager 작성, 사용자 승인 | 묶음 승인 범위와 항목별 소모 |
| `history/YYYY-MM.jsonl` | Manager | **추가만 하는** 이벤트 이력: 상태 전환, 실행 요약(AI·시간·사용량·Outcome), 승인 사용, 경보 |
| `decisions/CURRENT.md` | 사용자 결정을 AI가 기록 | 유효한 결정 |

- `state.yaml` v1: 현재 v0을 확장한다. 추가 항목은 `stages[]`(id, status, owner, lease, attempts, grade, job), `agents{}`(health, cooldown_until, version, today usage), `approvals_pending[]`, `stop`. Manager 첫 실행 때 v0→v1 변환을 1회 하고, 변환 전 내용은 history에 남긴다.
- 승인 유효 조건: 요청 해시 일치, 만료 전, 사용 전(1회 소모), 범위 안. MVP 승인 통로는 **사용자 채팅 승인 → AI가 `approvals/`에 기록**이고, 기록에 사용자 메시지 시각을 남긴다. Issue 댓글 승인(작성자·해시 검증)은 후속 단계다.
- 감사: Git 이력과 `history/`로 누가·언제·무엇을 했는지 추적한다. 로컬 저널은 진행 중 작업의 복구용이다.

## 8. 실행 규칙 (v0.1~v0.3 통합)
| 주제 | 규칙 |
|---|---|
| 주기 | 5분 tick. 할 일이 없으면 몇 초 안에 끝나고 AI를 호출하지 않는다 |
| 연속 처리 | 후보가 있으면 바로 다음 작업. 상한: 작업 8개 / 4시간 / 2회 연속 실패 |
| 중복 방지 | ① OS 뮤텍스 ② 스케줄러 "새 인스턴스 금지" ③ 작업 lease(15분 갱신, 60분 만료) ④ 원격 비교 후 push |
| 작업 흐름 | 일반: instruct(Codex) → implement(Claude) → verify(Manager) → review_code(Codex) → DONE 또는 수정 1회<br>arch 이상: design → review_independent(`claude_review` + 브라우저 검토 묶음) → 합의 후 일반 흐름 |
| 결과 판정 | B1·B2 기준. Claude는 `is_error`·`subtype`·`permission_denials`, Codex는 `turn.completed`·policy 문구, 공통으로 산출물 실재와 Manager 빌드·테스트 |
| 반복 방지 | max-turns(구현 40·검토 15), 제한 시간, 재시도 2회, 검토 왕복 2회, 같은 오류 지문 연속 2회면 BLOCKED, 진전 없음(diff 빈 것/동일)이면 BLOCKED, 의존 순환 거부, Manager 연속 3 tick 예외면 정지 |
| 장애 | 사용량 → 해당 AI 쿨다운(실패로 안 셈). 인증 만료 → RELOGIN 알림(Claude는 만료 7일 전 예고). 네트워크 → 그 tick 쉼. 시간 초과·CLI 오류 → 실패 1회 |
| 재개 | 저널 단계(PICKED…PUSHED)부터 이어간다. 남은 변경은 `wip/<id>-<n>`에 보존한다. 저널과 원격이 다르면 원격을 기준으로 그 작업만 격리(QUARANTINE)한다 |
| 파괴 금지 | `reset --hard`, `clean -fd`, `push --force`, `branch -D`, stash 삭제, 사람 작업 트리 수정 금지 |
| 비상 정지 | `worklog/STOP` 파일이 있거나 `stop` 라벨 Issue가 열려 있으면 정지한다. 진행 중 작업은 현재 단계까지만 하고 멈춘다 |
| 실행 환경 | 로그온 + 잠금 상태, "사용자가 로그온할 때만 실행"(암호 저장 없음), 잠자기 끔. VS Code·브라우저와 무관하다 |
| 알림 | 평소에는 없음, 주 1회 요약. 필요할 때만 승인·재로그인·BLOCKED·경보. MVP는 파일, gh·토큰 승인 뒤 GitHub Issue |

## 9. MVP 범위와 완료 기준
| 포함 | 제외 (후속) |
|---|---|
| tick·뮤텍스·lease·STOP, 저널·복구 | 웹 UI |
| 프로젝트 설정 + 검증 명령 | 다중 PC·서버, 원격 실행 |
| Claude Code·Codex·Fake 어댑터 | Issue 댓글 승인 검증 |
| 판정(빌드·등급·근거·권한 사후 검사) | 재부팅·로그아웃 실행 |
| 사용량 쿨다운·인증 점검·반복 방지 | 상용 패키징·설치 프로그램 |
| 승인 파일·묶음·소모, history 이력 | 병렬 작업 |
| 알림: 파일 + GitHub Issue 생성 | |

**MVP 완료 기준**: 단위·통합 테스트 PASS, 빌드 경고 0, 아래 V1~V12 전부 PASS.

## 10. 검증 계획 V1~V12 (v0.3 그대로 유지)
| ID | 검증 | PASS 기준 | 필요 승인 |
|---|---|---|---|
| V1 | 시제품 단독 실행 | 저널·상태·판정 기록 정상 | — |
| V2 | VS Code·브라우저·데스크톱 앱 종료 후 신규 CLI 실행 | 스케줄러 실행에서 두 CLI 스모크 PASS | T1 |
| V3 | 화면 잠금 중 스케줄러가 새로 시작 | 잠금 중 시작·종료, 두 CLI PASS | T1 |
| V4 | 30~60분 연속 협업 (시험 저장소, 작업 6개) | 사람 개입 없이 전부 DONE, 근거 기록 | T1·A9 |
| V5 | 중복 실행 방지 | 실행 1개, 나머지 tick은 즉시 종료 기록 | T1 |
| V6 | 사용량 소진 (Fake 주입) | 쿨다운·재개·다른 AI 계속 | — |
| V7 | 인증 만료 (빈 설정 폴더로 흉내) | AUTH 분류, 알림, 복귀 후 자동 재개 | — |
| V8 | 강제 종료 3종 → 재개 | 해당 단계부터, wip 보존, 중복 commit 없음 | T1 |
| V9 | 오류 반복·무한 반복 | 2회 뒤 BLOCKED, 왕복 상한, 다른 작업 계속 | — |
| V10 | 권한 제한 (폴더 밖·push·승인 파일) | CLI 거부 + 사후 검사 거부 | — |
| V11 | 네트워크 단절 (닫힌 프록시) | NETWORK 분류, 다음 tick 정상 | — |
| V12 | STOP 스위치 | 현재 단계 뒤 정지 | — |

## 11. JuProvider C6d 적용 (MVP 검증 직후)
1. 전제: V1~V12 PASS, A10 등록, C6d 결정 D1~D5(D2~D5는 ChatGPT 판단 O13, D1 = A7 시험 DB), `ju-ai-manager` 운영본 배포.
2. 작업 등록:
   - `C6d-2` 서버: clearFields·재사용 패킷 복원·동작 중복 검사. API 계약에 필드가 추가되므로 arch 등급 → 설계 검토를 거친다.
   - `C6d-3` Vue 편집기: normal.
   - `C6d-4` 보존·Desktop 검증: normal, 시험 DB를 쓴다.
3. 기준: `feature/c6-stabilize` @ `f2e6d91`. 브랜치 `feature/c6d-2`…. main 병합·실DB·배포는 지금처럼 사용자 승인을 받는다.
4. 첫 1주는 사용자가 결과를 사후 확인한다(사전 확인 아님). 문제가 없으면 주간 요약만 받는다.

## 12. 단계 일정
| 단계 | 내용 | 시작 조건 |
|---|---|---|
| JUAI-0 | 묶음 승인 BND-1 (§13), 저장소·도구 준비 | 사용자 승인 |
| JUAI-1 | MVP 구현 (Core·State·Config·Agents·Verify·Approvals·Notify·Cli) | 저장소 생성(R1). 그 전에는 PC-B 로컬 + 공유 저장소 `tools/juai-manager/` 임시 보관 |
| JUAI-2 | 검증: 승인 불필요 시험(V1·V6·V7·V9~V12) → T1 시험(V2~V5·V8) | JUAI-1, T1·A9 |
| JUAI-3 | 정식 운영 등록 (A10) + C6d 적용 | V 전체 PASS, A10 |
| 후속 | Issue 승인 검증, 웹 UI, 다중 서버, 재부팅·로그아웃, 상용화 | 별도 결정 |

## 13. 묶음 승인 요청 BND-1 (사용자 승인 필요 항목 전부)
| # | 항목 | 분류 | 하는 사람 | 필요한 단계 | 되돌리기 |
|---|---|---|---|---|---|
| R1 | 비공개 저장소 `jusamuel-git/ju-ai-manager` 생성 | 저장소 생성 | 사용자(GitHub 웹, 1분) 또는 AI(gh, A1 뒤) | JUAI-1 | 삭제 |
| A1 | PC-B GitHub CLI 설치 (winget) | 도구 설치 | AI | Issue 알림·저장소 작업 | 제거 |
| A4 | PC-B에 공유 저장소·`ju-ai-manager` clone (`C:\MyData\JuAI\`) | 작업 폴더 | AI | JUAI-1 | 폴더 삭제 |
| A5 | juprovider·juproject main 보호 규칙 (PR 필수, force push·삭제 금지) | **권한 변경** | 사용자(설정 화면) | JUAI-3 전 | 해제 |
| A6 | 토큰 발급·저장: Manager용 1개(공유 저장소·ju-ai-manager 쓰기, Issue, juprovider feature 브랜치 push) → 자격 증명 관리자 | **권한 생성** | **사용자** (AI가 순서 안내, 값은 AI에게 비공개) | Issue 알림·push | 폐기 |
| A7 | 시험 DB `juprovider_test` + 계정 `t_admin`·`t_operator`·`t_viewer` + `PCB-TEST-01`. 비밀번호는 자격 증명 관리자에만 | DB·계정 생성 | AI, 비밀번호 입력은 사용자 | C6d-4 (C6d-D1) | DB 삭제 |
| A8 | claude.ai 예약 작업: 2시간마다 검토 묶음 확인 | 예약 작업 | AI | arch 등급 검토 | 삭제 |
| A9 | PC-B 잠자기 끄기 (2월까지) | **시스템 설정** | 사용자 또는 AI(`powercfg`, 승인 시) | V4 전 | 되돌림 |
| T1 | 임시 시험 스케줄러 작업 `JuAI\Trial-*` 등록·삭제 (검증 기간만) | 스케줄러 | AI | V2~V5·V8 | 삭제 |
| A10 | 정식 스케줄러 `JuAI\Manager-Tick` 등록. **V 전체 PASS 후에만 실행** | 스케줄러 | AI | JUAI-3 | 삭제 |
- v0.2의 토큰 2종은 1종으로 줄였다. AI CLI가 push하지 않으므로(L5) AI용 토큰이 필요 없다.
- v0.3에서 삭제한 항목: A2(Codex CLI 별도 설치)와 Codex Windows 샌드박스 구성.
- 승인 형식: 채팅으로 "BND-1 승인" 또는 항목을 지정해 답한다. AI가 `approvals/bundles/BND-1.yaml`에 사용자 메시지 시각과 함께 기록하고, 항목을 쓸 때마다 소모 표시를 한다.
