# AI 협업 상태 정보·기본값 진행 설계 (초안, 2026-12-23, Claude)

목적: 사용자가 정해진 관문에서만 답하고, 답이 없으면 **권장안으로 일정 시간 뒤 자동 진행**하는 구조. 이를 위해 ChatGPT·Claude·사용자가 같은 **상태 정보 한 곳**을 보고 움직인다.
관련: [자율 진행 의견](2026-12-23_ai_autonomy_opinion.md). ChatGPT 정리안과 합쳐 확정한다. 초안 상태 파일: [`worklog/state.yaml`](../../worklog/state.yaml).

## 1. 12/23 사용자 결정 (반영)
| # | 결정 | 이 설계에 주는 영향 |
|---|---|---|
| 1 | PC-B에 Claude Code 설치 허용 | Claude가 PC-B에서 셸·git·dotnet 직접 실행. 화면 클릭 실행은 비상용 |
| 2 | Jenkins feature CI는 나중. 확인에 꼭 필요하면 추가 가능 | 당분간 독립 검증 = PC-B 로컬 빌드 + 별도 검증 세션 |
| 3 | 관리자 계정은 목적별로 세분 | §5 계정 체계 |
| 4 | Tomcat 상시 구동은 서버 도입(2월, 회사 솔루션 오픈 시점) 때 | 그 전까지 "서버 꺼짐"은 스크립트가 자동 기동, 상태 `env.server` 로 기록 |
| 5 | 결정은 권장안 + 일정 시간 지나면 진행 | §3 기본값 진행 규칙 |

## 2. 상태 정보 (한 파일)
- 위치: `worklog/state.yaml` (사람·AI 모두 읽고 쓰기 쉬운 YAML). `worklog/CURRENT.md` 는 사람이 보는 요약으로 줄이고, **판단은 state.yaml 만 보고** 한다.
- 쓰는 규칙: 바꾼 쪽이 `updated_at`·`updated_by` 갱신 후 바로 commit/push. 시작 전에 항상 pull (충돌 시 나중 쪽이 다시 읽고 재작성).

### 2.1 항목
| 항목 | 내용 |
|---|---|
| `current` | 지금 단계 1개: `stage`, `status`, `owner`(다음에 움직일 쪽), `risk`(L/M/H), `instruction`(지시 문서), `branch`, `head`, `last_result`, `since` |
| `queue` | 승인된 다음 단계 목록 (G1 묶음 승인 범위) |
| `decisions` | 열린 결정: `id`, `question`, `options`, `recommended`, `reversible`, `gate`, `raised_at`, `deadline`, `status`, `answer`, `answered_by` |
| `user_tasks` | 사람만 할 수 있는 일(로그인·물리 조작·설치 승인): `id`, `what`, `why`, `blocking`(막는 단계) |
| `unverified` | 미검증 항목 (PASS 와 섞지 않음) |
| `env` | 실행 환경 상태: `executor`(PC-B Claude Code 등), `server`(8081 상태·확인 시각), `test_db`, `ci` |
| `rules` | 기본 대기 시간 등 정책 값 (§3) |

### 2.2 단계 상태와 다음 행동
| status | 뜻 | owner | 다음 행동 |
|---|---|---|---|
| `READY` | 지시 있음, 시작 가능 | claude | Claude 시작 → `IN_PROGRESS` |
| `IN_PROGRESS` | 구현·빌드·테스트 중 | claude | 끝나면 결과 문서 + `REVIEW` (FAIL 이면 `BLOCKED`) |
| `REVIEW` | 결과 검토 대기 | chatgpt | 판정 PASS → `DONE`, 수정 요청 → `READY`(새 지시) |
| `NEEDS_DECISION` | 열린 결정이 단계를 막음 | user | 답 또는 기한 경과(§3) → `READY` |
| `NEEDS_USER` | 사람만 할 수 있는 일 대기 | user | 완료 표시 → 원래 상태 |
| `BLOCKED` | FAIL·범위 밖·오류 | chatgpt(원인 판단) | 조치안 결정 → `READY` 또는 `NEEDS_DECISION` |
| `DONE` | 완료 | — | `queue` 다음 단계를 `READY` 로 (G1 범위 안일 때만) |

### 2.3 위험 등급과 검토 관문
| risk | 예 | REVIEW 처리 |
|---|---|---|
| L | 문서, 조사, 테스트 추가, feature 브랜치의 작은 수정 | Claude 자체 검증(별도 세션) PASS 면 ChatGPT 검토를 기다리지 않고 `DONE` (ChatGPT 는 나중에 확인) |
| M | 기능 구현(feature 브랜치), 시험 DB 사용 | ChatGPT 검토를 기본 대기 시간만큼 기다리고, 없으면 권장 처리로 `DONE` |
| H | §4 G2 작업이 포함된 단계 | 사용자 승인 필수, 시간 경과로 진행 안 함 |

## 3. 기본값(권장안) 진행 규칙
1. 모든 결정은 `recommended` 와 `reversible` 를 반드시 적는다. 권장안이 없는 결정은 만들지 않는다.
2. `deadline` = `raised_at` + `rules.default_wait` (제안: **24시간**, 사용자 결정). 결정마다 짧게/길게 바꿀 수 있다.
3. 기한이 지나면:
   - `reversible: true` 이고 `gate` 가 G2 가 아니면 → `status: defaulted`, `answer: recommended`, `answered_by: timeout` 기록 후 진행.
   - 그 외(되돌릴 수 없음, G2) → 계속 대기. 다음 보고에 "대기 중" 으로 다시 올림.
4. 기본값으로 진행한 결정은 다음 결과 문서 맨 위에 "기본값 진행 n건" 으로 모아 보고. 사용자가 나중에 뒤집으면 되돌리는 단계를 새로 만든다.
5. 사용자가 "보류" 라고 답하면 기한을 없앤다 (`status: held`).
6. 확인 시점: 각 AI 가 세션 시작할 때 + (가능하면) Claude 예약 작업이 주기적으로 state.yaml 을 읽어 기한 경과를 처리. 예약 작업은 사용자 승인 후 설정.

## 4. 관문 (사용자 승인 범위)
| 관문 | 내용 | 시간 경과 진행 |
|---|---|---|
| G1 | 단계 묶음 승인 (`queue` 에 넣는 것) | 아니오 |
| G2 | 실제 DB 적용, WAR 배포, main 병합, Tomcat 서비스 전환, 비밀 값 다루기, 도구 설치, 계정 생성 | **아니오** |
| G3 | 물리 조작, 운영 계정 로그인, Windows 승인 창 | 아니오 (`user_tasks`) |
| 그 외 | feature 브랜치 commit/push, 빌드·테스트, 문서, 시험 DB 안의 데이터 변경(시험 DB 생성 이후) | 상시 허용 |

## 5. 관리자 계정 체계 (결정 3)
| 계정 | 권한 | 어디서 | 비밀번호 |
|---|---|---|---|
| `admin` (운영) | 어드민 | 실제 DB | **사용자만** 앎. AI 사용 안 함 |
| 사용자 개인 계정(예: `jusamuel`) | 어드민 | 실제 DB | 사용자만. 일상 관리용, `admin` 은 비상용 |
| `t_admin` | 어드민 | **시험 DB 만** | PC-B Windows 자격 증명 관리자에만 저장, 스크립트가 읽음 (화면·로그·Git·대화에 안 나옴) |
| `t_operator` | 운영자(조회·등록·수정, 삭제 없음) | 시험 DB | 위와 같음 — 403 경계 시험 |
| `t_viewer` | 조회만 | 시험 DB | 위와 같음 — 화면 버튼 숨김·403 시험 |
| Desktop Client `PCB-TEST-01` | Client Key | 시험 DB | 키는 시험용 client.json 에만 (git 제외) |
- 계정 생성 자체는 G2(사용자 승인 후 1회). 이후 시험 DB 안의 계정 비밀번호 재설정은 AI 가 해도 됨(시험 DB 한정).
- 로그에서 AI 실행을 구분하려고 시험 계정은 `t_` 접두어.
- 전제: 시험 DB(`juprovider_test`) 생성 승인 — C6d 결정 D1 과 같음.

## 6. 하루 흐름 예
1. 사용자: (필요할 때만) state.yaml 의 열린 결정에 답하거나 "다음".
2. Claude(PC-B Claude Code): pull → `current.status` 확인 → READY 면 지시대로 구현·로컬 빌드·테스트 → 결과 문서 → state.yaml 갱신·push.
3. ChatGPT: pull → REVIEW 면 판정, BLOCKED 면 조치안, 다음 지시 작성 → state.yaml 갱신·push.
4. 기한 지난 되돌릴 수 있는 결정은 권장안으로 처리되고 다음 보고에 모아 표시.

## 7. 지금 상태 → 초안 state.yaml 에 옮긴 것
- current: C6d-2 `NEEDS_DECISION` (C6d D1~D5 열림, 12/01 제기).
- 12/23 결정 5건은 `answered`.
- user_tasks: PC-B Claude Code 설치·로그인(사용자), 시험 DB·시험 계정 생성 승인.
- unverified: C6c CH4, 케이블 분리·자동 복구, 앱 가상 장치·오프라인 캐시.

## 12/23 04:04 사용자 결정 (추가)
- 기본 대기 시간 → **ChatGPT 가 결정마다 정함** (state.yaml `deadline`).
- 위험 등급·L 단계 처리 → **ChatGPT 판단** (설계 담당이므로).
- 사용자 작업이 진행을 막으면 사용자가 ChatGPT 에 맡김 → 이후는 협업 규칙(§2~§4)대로 진행.
- 따라서 `rules.decision_authority: chatgpt`. 단 G2 는 사용자가 따로 바꾸기 전까지 사용자 승인 유지(`g2_requires_user: true`).

## 남은 확인 (ChatGPT 판단 후 필요 시 사용자에게)
1. ~~기본 대기 시간~~ → ChatGPT
2. ~~위험 등급 L 처리~~ → ChatGPT
3. 시험 DB `juprovider_test` 생성과 시험 계정 4종 생성 (G2, 1회)
4. Claude 예약 작업으로 state.yaml 주기 확인 (예: 하루 2회)
