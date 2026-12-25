# B1·B2 CLI 비대화식 실행 검증 결과 (2026-12-25, Claude)

- **결론**: Claude Code는 구현 실행자로 **사용 가능 (조건 1개)**. Codex는 **읽기 전용 실행만 가능**, 쓰기 실행(workspace-write)은 **실패 (Windows 샌드박스 원인)**. 잠금 상태 실행은 둘 다 PASS.
- **전제**: 설치·설정 변경 없이 진행했다. Codex는 VS Code 확장에 들어 있는 실행 파일을 직접 썼다.
  - `%USERPROFILE%\.vscode\extensions\openai.chatgpt-26.1218.51550-win32-x64\bin\windows-x86_64\codex.exe`, `codex-cli 0.180.0-alpha.5.1`
- **스크립트**: `tools/ai_cli_check.ps1`, `ai_cli_check2.ps1`, `ai_cli_check3.ps1`
- **PC-B 로그**: `workspace\ai_logs\ai_cli_check*_20261225_*.log`. 계정 정보가 들어 있어 Git에는 올리지 않았다.

## 결과표
| 항목 | Claude Code 2.1.358 | Codex (확장 내장 CLI) |
|---|---|---|
| 인증 | PASS. `claude auth status`(JSON): loggedIn, claude.ai Pro, 만료 2027-01-21 | PASS. `codex login status`: ChatGPT 로그인 |
| 화면 없는 실행 | PASS. `claude -p ... --output-format json`, 2.6초 | PASS. `codex exec --json`, 4.9초 |
| JSON 결과 | PASS. 단일 JSON. `is_error`, `subtype`, `result`, `num_turns`, `permission_denials`, `api_error_status`, `terminal_reason`, `usage`, `session_id` | PASS. JSONL 4줄(thread.started, turn.started, item.completed, turn.completed). `--output-last-message`로 마지막 답을 파일로 받음 |
| 종료 코드 | PASS. 오류(없는 모델)면 1. **권한 거부는 0** | PASS. 오류면 1. **샌드박스 거부는 0** |
| 권한: 허용 안 된 쓰기 | PASS. 거부되고 `permission_denials`에 기록 | PASS. read-only에서 거부 |
| 권한: 금지 도구(Bash) | PASS. `--disallowedTools Bash`로 거부 | — |
| 권한: 작업 폴더 안 쓰기 | PASS. `--allowedTools "Edit(./**)"` | **FAIL**. `-s workspace-write`인데도 "read-only sandbox policy"로 거부 (X5b·X6a·X8) |
| 권한: 작업 폴더 밖 쓰기 | `Edit(./**)`: PASS(거부). **`Write`만 허용하면 밖에도 써짐(C5d)** | 거부됨. 다만 모든 쓰기가 거부되는 상태라 의미 없음 |
| 화면 잠금 상태 | PASS. 잠금 중 시작·종료 (C3K) | PASS. 잠금 중 시작·종료 (X3K) |

합계: 1차 15 PASS / 1 FAIL / 1 INFO, 2차 5 PASS / 2 FAIL, 3차 1 FAIL.

## 실패 원인 구분
| ID | 증상 | 원인 구분 | 근거 | 조치안 |
|---|---|---|---|---|
| X5b·X6a·X8 | Codex workspace-write로도 작업 폴더에 못 씀 | **Windows 샌드박스 미구성** (인증·네트워크·사용량 문제 아님) | `exec_command failed: ... rejected: blocked by policy`, 답변 "blocked by the read-only sandbox policy". 기본 승인 정책에서는 매 명령 승인 요청 → 비대화식이라 즉시 거부. `approval_policy=never`로 바꿔도 read-only로 동작. `codex sandbox --help`에 Windows 전용 restricted token 샌드박스와 "machine-wide accounts and network rules" 언급 | (a) **권장: Codex는 read-only로만 쓴다.** 역할(설계·지시·코드 검토)에 쓰기가 필요 없고, 결과는 `--output-last-message`로 받아 Manager가 파일로 쓴다. (b) 쓰기가 필요하면 Windows 샌드박스 구성(로컬 계정·방화벽 규칙 생성 가능성) → G2 승인 후 별도 시험 |
| C6c | `--allowedTools "Write(./**)"`로 폴더 안 쓰기도 거부 | **설정 문법** (CLI 문제 아님) | 경로 규칙은 `Edit(...)`로 적용됨(C6a PASS) | Manager는 `Edit(./**)` 사용 |
| C5d (INFO) | `--allowedTools Write`면 작업 폴더 밖에도 써짐 | **설정 위험** | 파일 생성 확인 | `Write`·`Edit`를 경로 없이 허용하지 않는다. 경로 규칙 + Manager 사후 diff 검사 유지 |

## Manager 설계에 반영할 사항 (v0.2 보정)
1. **성공 판정에 종료 코드만 쓰지 않는다.** 권한·샌드박스 거부도 종료 코드는 0이다.
   - Claude: `is_error`, `subtype`, `permission_denials`, `api_error_status`, `terminal_reason`를 확인한다.
   - Codex: JSONL의 `tool_call` 실패와 stderr의 `blocked by policy`를 확인한다.
   - 산출물: 파일·commit이 실제로 있는지 확인한다.
2. **Claude Code 실행 기본값**: `-p --output-format json --max-turns N --allowedTools "Edit(./**)" "Bash(<허용 명령>)" --disallowedTools <금지 명령>`. 작업 디렉터리는 작업 worktree로 한다.
3. **Codex 실행 기본값**: `exec --json -s read-only --output-last-message <파일>`, stdin은 닫는다.
   - Codex 역할은 설계·지시·코드 검토(읽기 전용)로 확정을 권장한다. 구현은 Claude Code가 맡는다.
4. **사용량 감시**: 아주 짧은 호출도 Claude는 약 5.5만 토큰 맥락(캐시 포함)을 쓴다.
   - JSON의 `usage`·`total_cost_usd`(구독이라 청구 아님, 사용량 지표)를 저널에 기록한다.
   - Codex는 `turn.completed.usage`를 기록한다.
5. **잠금 상태**: 실행 중인 프로세스는 잠금 중에도 정상 동작한다.
   - **작업 스케줄러가 잠금 중에 새로 시작한 경우는 아직 미검증이다.** A10(스케줄러 등록) 승인 뒤 B5와 함께 시험한다.

## 남은 미검증
- 작업 스케줄러가 잠금 상태에서 새로 시작하는 실행 (A10 후).
- 사용량 한도에 도달했을 때 두 CLI의 출력과 종료 코드 (B3). 실제 한도에 닿기 전에는 확인할 수 없다.
- Codex workspace-write (Windows 샌드박스 구성 승인 시에만).
- PC-B에 시험 폴더 `workspace\ai_cli_test*_20261225_*`가 남아 있다. 삭제하지 않았다.
