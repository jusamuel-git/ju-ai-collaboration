# JuAI Manager 설계 v0.2 (2026-12-25, Claude)

- 기준: [v0.1](2026-12-25_juai_manager_design.md). 사용자가 조건부 승인했고, 이 문서는 ChatGPT 검토 7항목을 반영한 **변경분**이다. 바뀌지 않은 부분은 v0.1을 따른다.
- 실행 조건: 실제 설치·저장소 생성·DB 변경은 **사용자 묶음 승인(§9 A) 뒤에만** 한다.

## 변경 요약
| # | ChatGPT 검토 | v0.1 | v0.2 |
|---|---|---|---|
| 1 | 5분 주기 | 30분 | **5분 간격 가벼운 점검(tick)**. AI 호출은 할 일이 있을 때만 |
| 2 | 즉시 다음 작업 | 깨울 때 1작업 | 한 번 깨면 **할 일이 없거나 한도에 닿을 때까지 연속 처리** |
| 3 | 중복 실행 방지 | 잠금 파일 | **4중 방지**: OS 뮤텍스 + 스케줄러 설정 + 작업 임대(lease) + 원격 비교 후 push |
| 4 | 권한 분리 | AI 권한 제한 | **주체별 권한 표**. GitHub 규칙으로 main 보호, AI는 승인·상태 파일을 쓸 수 없음 |
| 5 | 승인 검증 | Issue 댓글 | 작성자·시각·**요청 해시**·만료·실행 직전 재검증 |
| 6 | 브라우저 교차 검토 | 자동 고리 밖 | **검토 묶음 + 예약 실행**. Claude 쪽은 claude.ai 예약 작업, ChatGPT 쪽은 확인 후 결정 |
| 7 | 안전한 복구 | 저널 재개 | **파괴 금지 원칙**, 불일치는 격리, 비상 정지 스위치 |

## 1. 5분 주기와 연속 처리
```
tick(5분) ─ 뮤텍스 획득 실패? → 즉시 종료
          ─ STOP 스위치? → 종료
          ─ git fetch (공유 저장소) ─ 변경 없음 & 진행 중 작업 없음 & 대기 승인 없음 → 종료 (≈수 초, AI 호출 0)
          ─ 복구 점검(§7) → 승인 확인(§5) → 작업 선택
          ─ loop: 작업 실행 → 검증 → 상태 기록·push → 다음 후보 즉시 선택
                  종료 조건: 후보 없음 | AI 쿨다운 | 일일 한도 | 연속 실행 4시간 | 실패 2회 연속
```
- 스케줄러 설정: 5분 반복, **"이미 실행 중이면 새 인스턴스 시작 안 함"**, 사용자 로그온 시 실행, 시작 시 1회.
- 작업이 오래 걸려도 tick은 뮤텍스에서 바로 끝나므로 쌓이지 않는다.
- GitHub 접근: tick마다 fetch 1회, Issue 조회는 대기 중인 승인이 있을 때만. API 한도에 넉넉히 든다.

## 2. 중복 실행 방지
| 층 | 방법 | 막는 것 |
|---|---|---|
| L1 | Windows 이름 있는 뮤텍스 `Global\JuAIManager` (프로세스가 죽으면 OS가 자동 해제) | 같은 PC에서 두 번 실행 |
| L2 | 스케줄러 "새 인스턴스 시작 안 함" | 스케줄러의 중복 기동 |
| L3 | 작업 임대: `state.yaml`의 `lease: {run_id, host, started, expires}`. 갱신 15분, 만료 60분 | 다른 PC·사람이 같은 작업을 동시에 실행 (2월 서버 이전 때 포함) |
| L4 | 상태 push 전 `fetch` → 원격 HEAD가 내가 읽은 것과 다르면 push하지 않고 다시 읽어 판단 (`--force` 금지) | 사람과 Manager가 동시에 상태를 바꿈 |
- 사람이 직접 진행하려면 `owner: user`로 바꾼다. Manager는 그 작업을 건드리지 않는다.

## 3. 권한 분리
| 주체 | 할 수 있음 | 할 수 없음 |
|---|---|---|
| 사용자 | 모든 것, G2 승인 | — |
| Manager | 공유 저장소 상태·승인·저널 기록, Issue 생성·닫기, 작업 worktree 만들기, 빌드·테스트 실행 | 제품 코드 수정, main 병합, 배포, 실DB 접속 |
| 구현 AI (Claude Code) | 작업 worktree 안 편집, 빌드·테스트, **지정된 feature 브랜치**에 commit·push, 시험 DB(`t_*`) 접속 | `approvals/`·`worklog/state.yaml`·`decisions/` 수정, main·다른 브랜치 push, 설치, 비밀 값 읽기 |
| 검토 AI (Codex, `claude_review`) | 읽기, 검토 문서 작성 | 제품 코드 수정, push |
| 브라우저 AI | 공유 저장소 검토 문서 작성 | 제품 저장소 쓰기 |

강제 방법 (말이 아니라 장치로 막는다):
1. **GitHub 규칙(ruleset)**: `juprovider`·`juproject`의 main은 PR 필수·force push 금지·삭제 금지. 사용자만 병합한다.
2. **토큰 분리**: Manager 토큰과 AI 토큰을 따로 두고 둘 다 Windows 자격 증명 관리자에 보관한다. AI 실행 환경에는 그 작업에 필요한 토큰만 넣고, 실DB 접속 정보는 넣지 않는다.
3. **Manager 사후 검사**: AI가 만든 commit이 `approvals/`·`state.yaml`·`decisions/`를 건드렸거나 지정 브랜치 밖에 있으면 결과를 거부하고 BLOCKED로 둔다.
4. **CLI 권한 설정**: Claude Code는 허용·거부 명령 목록(`git push origin main`, `winget`, `npm i -g`, `sqlcmd` 실DB 접속 등 거부), Codex는 쓰기 범위를 작업 폴더로 제한하는 샌드박스. 실제 옵션은 Phase 0에서 확인한다.
5. **pre-push 훅**: worktree에 두는 보조 장치. 우회될 수 있어 1~3이 본 장치다.

## 4. 브라우저 교차 검토
- 대상: `arch`·`risk`·`release` 등급(DB·API·인증·삭제·배포)과 설계 문서.
- 흐름:
  1. Manager가 검토 묶음 `reviews/pending/<id>.md`를 만든다(질문, 관련 diff/문서 경로, 판정 형식).
  2. 검토자가 `reviews/<chatgpt|claude>/<id>_review.md`에 `verdict: approve|revise|reject`와 근거를 쓴다.
  3. Manager가 읽고 진행한다.
- **Claude 쪽**: claude.ai 예약 작업(클라우드 세션)이 2시간마다 `reviews/pending/`을 확인하고 검토를 쓴 뒤 공유 저장소에 push한다. PC-B가 꺼져 있어도 동작한다. 만들기 전에 사용자 승인이 필요하다(A8).
- **ChatGPT 쪽**: ChatGPT가 저장소를 읽고 쓰며 예약 실행하는 방법이 있는지 Phase 0에서 확인한다(B6).
  - 있으면 같은 방식으로 쓴다.
  - 없으면 자동 고리 안에서는 Codex가 ChatGPT 쪽 검토를 맡고, 사용자가 ChatGPT와 대화할 때 밀린 묶음을 보여 준다.
- 대기 규칙:
  - 되돌릴 수 있는 `arch` 등급: 24시간 안에 브라우저 검토가 없으면 Codex + `claude_review` 두 CLI 검토로 진행하고 기록을 남긴다.
  - `risk`·`release`·G2: 브라우저 검토와 사용자 승인을 **기다린다**. 그동안 독립 작업은 계속한다.

## 5. 승인 검증
승인 요청 파일 `approvals/<id>.yaml`은 Manager만 쓴다.
```yaml
id: APR-0007
action: db_create            # 허용 목록: tool_install, repo_create, db_create, account_create, ruleset_change, schedule_create, ...
target: juprovider_test@PC-B
detail: "시험 DB 생성, 스키마 v현재"
request_sha: <action+target+detail의 SHA-256 앞 12자>
requested: 2026-12-26T10:00+09:00
expires: 2027-01-09
issue: <Issue 번호>
status: pending|approved|rejected|expired|used
```
- **유효 조건(모두 충족)**:
  - 댓글 작성자 = `jusamuel-git`. GitHub API로 확인하고, 계정 ID로 대조한다.
  - 댓글 내용 = `/approve APR-0007 <request_sha>`. 해시가 다르면 무효이므로, 요청 내용이 바뀌면 다시 승인받아야 한다.
  - 댓글 시각이 `requested` 이후이고 `expires` 전이다.
  - 댓글이 수정되지 않았다(수정된 댓글은 무효).
- **실행 직전 재검증**: 승인 상태와 해시를 다시 확인한다. 한 번 쓴 승인은 `used`로 바꾸고, 묶음 승인은 범위 안 항목별로 소모한다.
- **묶음 승인**: `approvals/bundle-2026-12.yaml`에 항목 목록을 두고, 해시 하나로 묶음 전체를 승인한다. 범위 밖 요청은 새 승인이 필요하다.
- 작성자가 다르거나, AI가 `approvals/`를 건드렸거나, 해시가 맞지 않으면 **경보 Issue**를 만들고 해당 작업을 정지한다.

## 6. 안전한 복구 (v0.1 §5 보강)
**파괴 금지**: Manager와 AI 모두 `reset --hard`, `clean -fd`, `push --force`, `branch -D`, stash 삭제, 사용자 작업 트리(`workspace\juprovider` 등) 수정을 하지 않는다. 남는 변경은 `wip/<id>-<시도>` 브랜치로 보존만 한다.

| 상황 | 처리 |
|---|---|
| 저널과 원격 상태가 일치 | v0.1 §5.2대로 해당 단계부터 이어서 |
| 저널과 원격 상태가 불일치 (사람이 바꿨거나 기록 누락) | **원격 상태를 기준**으로 삼는다. 그 작업은 `QUARANTINE`(격리)으로 두고 알린다. 다른 작업은 계속 |
| 같은 작업 복구 2회 실패 | BLOCKED, 원인 요약 |
| Manager 자체가 연속 3 tick 예외 | 자동 정지하고 알림 Issue |
| 시험 DB를 바꾸는 작업 | 실행 전 백업, 실패 시 복원 시도, 결과 기록 (로컬 DB의 백업·복원 방식 재사용) |
- **비상 정지**: 공유 저장소에 `worklog/STOP` 파일이 있거나 `stop` 라벨 Issue가 열려 있으면 다음 tick부터 아무것도 하지 않는다. 진행 중인 AI는 안전 지점(현재 단계 종료)에서 멈춘다. 사용자가 휴대폰으로 할 수 있다.
- **재개 지시**: AI를 다시 실행할 때는 이전 시도의 로그 요약과 `wip` 브랜치를 함께 주고 "이어서"라고 지시한다. 같은 실수가 반복되면 2회째에 멈춘다.

## 7. 구성 변경 (v0.1 §2 대비)
- 뮤텍스, lease, 승인 검증기(GitHub API), 검토 묶음 생성기, STOP 점검을 추가했다.
- 공유 저장소 clone 위치는 `C:\MyData\JuAI\collab`이다. 사용자 작업 폴더와 분리한다.
- `ju-ai-manager` 저장소에는 Manager 소스, 테스트, 스케줄러 등록 스크립트, 설정 예시(비밀 값 제외)를 둔다.

## 8. Phase 순서 (변경)
| 단계 | 내용 | 완료 기준 |
|---|---|---|
| Phase 0 | §9 목록 | B 시험 전부 PASS |
| Phase 1 | tick·뮤텍스·lease·저널·복구·STOP, ClaudeCodeAgent, 검증기, 사후 권한 검사, 파일 승인 | 강제 종료 후 이어서 완료. 두 번 동시 실행 시 하나만 동작. AI의 main push와 승인 파일 수정이 거부됨 |
| Phase 2 | CodexAgent, 검토 고리, 사용량 쿨다운, 검토 묶음 + Claude 예약 검토 | C6d-2가 사람 개입 없이 DONE |
| Phase 3 | Issue 승인 검증(해시·작성자), 알림, 주간 요약 | 휴대폰으로 승인 1건 처리. 위조 승인(다른 계정·잘못된 해시) 거부 |

## 9. Phase 0 준비 목록 (확정안)
### A. 사용자 묶음 승인 대상 (G2) — 승인 전에는 아무것도 하지 않음
| # | 항목 | 하는 사람 | 되돌리기 |
|---|---|---|---|
| A1 | PC-B에 **GitHub CLI** 설치 (winget) | AI | 제거 가능 |
| A2 | PC-B에 **Codex CLI** 설치 (Node가 있으면 npm, 없으면 공식 설치 방법) + 사용자 로그인 | AI 설치, 로그인은 사용자 | 제거 가능 |
| A3 | 비공개 저장소 **`ju-ai-manager`** 생성 | AI(gh) 또는 사용자 | 삭제 가능 |
| A4 | PC-B에 공유 저장소 clone (`C:\MyData\JuAI\collab`) | AI | 삭제 가능 |
| A5 | **GitHub ruleset**: juprovider·juproject main 보호 (PR 필수, force push·삭제 금지) | 사용자(설정 화면) 또는 AI(gh, 관리자 토큰 필요) | 해제 가능 |
| A6 | **토큰 2종** 발급: Manager용(공유 저장소 쓰기 + Issue), AI용(제품 저장소 쓰기). 자격 증명 관리자에 저장 | **사용자** (값은 AI에게 보이지 않게) | 폐기 가능 |
| A7 | **시험 DB `juprovider_test`** + 계정 `t_admin`·`t_operator`·`t_viewer` + Desktop Client `PCB-TEST-01`. 비밀번호는 자격 증명 관리자에만 | AI(승인 범위 안) / 비밀번호 입력은 사용자 | DB 삭제로 되돌림 |
| A8 | claude.ai **예약 작업 생성**: 2시간마다 `reviews/pending/` 검토 | AI | 삭제 가능 |
| A9 | PC-B 전원: 잠자기 끄기, 로그온 유지 (2월까지) | 사용자 | 되돌림 가능 |
| A10 | PC-B 작업 스케줄러 등록 (5분 tick). **Phase 1 완료 뒤** 등록 | AI | 삭제 가능 |
- 승인 형식: 이번에 한해 채팅으로 "A1~A10 승인"(또는 일부)이라고 답하면 된다. Phase 3 이후로는 Issue 해시 승인으로 바뀐다.

### B. 승인 뒤 AI가 할 확인 시험
| # | 시험 | PASS 기준 |
|---|---|---|
| B1 | Claude Code 화면 없이 실행 (`claude -p`, 권한 설정 적용) | 시험 작업 1개 완료. 거부 목록 명령은 실제로 거부됨 |
| B2 | Codex 화면 없이 실행 (`codex exec`, 샌드박스) | 시험 작업 1개 완료. 작업 폴더 밖 쓰기 거부 |
| B3 | 사용량 제한 문구·종료 코드 확인 | 감지 방법 기록 |
| B4 | ruleset 확인: AI 토큰으로 main push | 거부됨 |
| B5 | 뮤텍스·스케줄러 중복 실행 시험 (Phase 1 시제품) | 하나만 실행 |
| B6 | ChatGPT 쪽 자동 검토 가능 여부 (저장소 연동·예약 실행) | 가능/불가 기록, 불가면 §4 대체안 |
| B7 | 시험 DB 접속 (`t_*` 계정), 실DB 정보가 AI 환경에 없는지 | 시험 DB만 접속됨 |
| B8 | GitHub API 승인 검증 시제품 (작성자·해시) | 위조 2종 거부 |

### C. 사용자가 해야 하는 일 (최소)
1. A1~A10 승인 여부 답하기 (일부만 승인해도 된다).
2. Codex 로그인 (A2 뒤).
3. 토큰 2종 발급·저장 (A6). 화면 순서는 AI가 안내한다.
4. 시험 계정 비밀번호 입력 (A7).
5. 전원 설정 (A9).
- 이 다섯 가지가 끝나면 평소에는 휴대폰 알림에만 응답하면 된다.

## 10. 열린 점
- B1·B2(화면 없는 실행)가 안 되면 자동화 전제가 무너진다. 안 되면 VS Code 확장을 화면 제어로 쓰는 방안이 있지만 불안정해서 권장하지 않는다. 그 경우 결과를 보고하고 재설계한다.
- 사용량: 구독 요금제의 실제 한도는 Phase 2 운영 첫 주 기록을 보고 일일 한도를 정한다.
