# 지금 할 일 (2026-10-28 08:30 기준 — 오늘 작업 PC는 PC-A, PC-B는 저녁 정리)

> **우선 작업 (10/28 09:12 사용자 지시): 금요일(10/30) 17시까지 Protocol CRUD 안정화.** 신규 기능 확대 중단.
> 기준: PR-1 `02ab18c` · PR-2 `157635a` · PR-3 `1d1c1ab` (`feature/protocol-ref`), SEC-S1 `4187280` (별도 브랜치).
> 보류(금요일 이후): SYSINFO-02(계획 검토 완료), SYNC-01, Designer, Updater. main merge/push·실제 DB 06 적용은 사용자 승인 전 금지.

단계 계획: v1.3 — ENV-0 → JU-0A → JU-0B → SYS-01 → JU-1A → JU-1B → JU-1C ✅ → JU-1c Desktop ✅ → **Protocol Reference Implementation — PR-1 `02ab18c` + PR-2 `157635a` 원격 브랜치 `feature/protocol-ref` (**PC-B 재현 PASS**), PR-3 보류**

## 대기 중
| 담당 | 내용 |
|---|---|
| 사용자 | **JuAI Manager v0.3 + 검증 계획 V1~V12 (12/25)** [v0.3](../reviews/claude/2026-12-25_juai_manager_design_v0.3.md) — 로그온+잠금 상태 스케줄러 실행 계약, Codex read-only·Claude 구현(O15), 결과 판정·무한 반복 방지 표, 장애 유형별 처리, 30~60분 연속 시험 묶음, 재부팅·로그아웃 분리(O16). 다음: Manager 시제품 → 승인 불필요 시험(V1·V6·V7·V9~V12). **대기: T1(임시 시험 스케줄러)·A9(잠자기 끄기) 승인** |
| 사용자 | **B1·B2 CLI 검증 (12/25)** [결과](../reviews/claude/2026-12-25_b1_b2_cli_result.md) — Claude Code: 인증·비대화식·JSON·종료코드·권한(`Edit(./**)`)·잠금 상태 PASS. Codex(확장 내장 CLI): 인증·비대화식·JSONL·종료코드·read-only·잠금 PASS, **workspace-write FAIL(Windows 샌드박스 미구성)** → Codex는 read-only 역할 권장. 거부도 exit 0이라 판정은 JSON·산출물로 |
| 사용자 | **JuAI Manager v0.2 + Phase 0 목록 (12/25)** [v0.2](../reviews/claude/2026-12-25_juai_manager_design_v0.2.md) — 5분 tick·연속 처리, 4중 중복 방지, 주체별 권한(ruleset·토큰 분리·사후 검사), 해시 승인 검증, 검토 묶음+예약 검토, 파괴 금지 복구·STOP. **대기: A1~A10 묶음 승인** |
| 사용자 | **JuAI Manager 초기 설계 v0.1 (12/25)** [설계](../reviews/claude/2026-12-25_juai_manager_design.md) — 작업 스케줄러가 30분마다 깨우는 C# 콘솔. 단일 상태 기록자, 한 번에 1작업·작업별 worktree, 프로그램 검증(빌드·등급·근거), 저널 기반 재개, AI 별 쿨다운·일일 한도, G2 묶음 승인 + GitHub Issue 승인·알림. v2 검토 7항목 반영. **오늘 결정: M1~M7** |
| ChatGPT | **협업 규칙 v2.0 역할 안 — Claude 독립 검토 (12/25)** [검토](../reviews/claude/2026-12-25_collab_v2_review.md) — 방향 동의(설계·검토, 구현·코드검토를 다른 회사 모델로 교차). 보완 7가지: 등급 지정·자동 상향, 근거 필수 칸, Codex 재실행 검증, 불일치 1회 반박 후 사용자, 브라우저 AI 깨우기(파일·예약), 실행자 1명·worktree, 자동 처리 범위 축소. 다음: ChatGPT 가 v2.0 문서화 |
| 사용자 | **Claude Code 확인·CLI 설치 (12/25 10:55)** — VS Code 확장 `anthropic.claude-code` 2.1.356 정상(VS Code 재시작 후 Claude Code 패널·로그인 화면 표시, 12/23 당시 VS Code 미재시작으로 안 보였던 것으로 추정). 터미널용 CLI 2.1.358 공식 설치(`%USERPROFILE%\.local\bin`, 설치 프로그램이 PATH 를 안 넣어 사용자 PATH 에 추가). **남은 일: 사용자 로그인(Claude.ai 구독), Codex 로그인** |
| 사용자 | **VS Code 에 Claude Code·Codex 확장 설치 (12/23 04:26)** — `anthropic.claude-code` 2.1.356, `openai.chatgpt` 26.1218.42203(+`openai.codex-audio`). 로그인 전. 터미널용 CLI 는 미설치. **12/23 저녁: 사용자 로그인 → 협업 규칙·자동 실행·최종 빌드 구성 정리** |
| ChatGPT | **A01~A02 환경·저장소 조사 완료 (12/23 04:11)** [결과](../reviews/claude/2026-12-23_a01_a02_result.md) — PC-B: Claude Code·Codex·gh·WSL·실제 Python 미설치, Node 24·.NET 10·JDK 21·Maven 있음. 8081 꺼짐(12/12 재부팅). juprovider `feature/c6-stabilize` @ f2e6d91 = origin, 내용 변경 없음(복원 기준 확인), main 4915759 ff 가능. juproject `feature/user-role-filter` @ f0d5467 깨끗. 공유 저장소는 PC-B 에 없음. `state.yaml` env 갱신. 다음: ChatGPT 가 UT-1(Claude Code 설치)·UT-3(Codex)·UT-4(clone) 판단 |
| 사용자 | **AI 자율 진행 구조 (12/23)** — 결정 O8~O12 기록. [의견](../reviews/claude/2026-12-23_ai_autonomy_opinion.md) · [상태 정보 설계](../reviews/claude/2026-12-23_collab_state_design.md) · 초안 [`state.yaml`](state.yaml). ChatGPT 정리안과 합쳐 확정 필요. 대기 시간·위험 등급은 ChatGPT 가 정함(O13). **다음: ChatGPT 가 state.yaml 확정·C6d D1~D5 판단·사용자 작업(UT-1·UT-2) 조율** |
| 사용자 | **C6d-1 조사·설계 제출 (12/01)** [설계](../reviews/claude/2026-12-01_c6d_design.md) — 기준 `feature/c6-stabilize` @ f2e6d91 (읽기만). 서버 계약·검사·DB·Sync·Desktop 은 C5c 로 준비됨, Vue 에만 수집 필드 없음. 문제: P1 "다시 사용" 시 패킷 물리 삭제(기존 버그), P2 수집 설정 지우기 불가(빈 값=유지), P3 저장마다 패킷 전체 교체, P4 칸 없는 필드 오류 안 보임, P5 START/STOP 중복 허용. 제안: C6d-2 서버(clearFields·재사용 패킷 복원·동작 중복 검사) → C6d-3 Vue 편집기 → C6d-4 보존·Desktop 검증. 결정 대기 D1~D5(시험 DB 등). 제품 코드·DB 변경 없음 |
| 사용자 | **C6 안정화 PASS (11/24 22:07)** [결과](../reviews/claude/2026-11-24_c6_stabilize_result.md) — `feature/c6-stabilize` @ `f2e6d91`(← 69433f9) push. 백업 정책(정상 마이그레이션 후 30일·10개, 최신 1개 유지, incident·.keep·기타 보호), LEGACY 이력·상태(자동 삭제 없음, 정리 절차는 설계만), Client 오류 안내 7종 코드 구분. 빌드 5종 PASS, 서버 62, Desktop 223/223. 앱: 기존·신규·v0 업그레이드(정리 12→10, LEGACY verified)·상위 버전·파일 잠금 확인. C6d 진행 승인(12/01) |
| 사용자 | **로컬 DB 마이그레이션 PASS (11/24 21:19)** [결과](../reviews/claude/2026-11-24_local_db_migration_result.md) — `feature/local-db-migration` @ `69433f9`(← 4409ade) push. 테이블별 DROP 재생성 제거, SCHEMA_VERSION 순차 마이그레이션(v0→v1 기준: 생성·컬럼 추가·키 다른 표는 _LEGACY_ 보존), 마이그레이션 전 백업·실패 시 복구, 상위 버전·경로 없음·구조 불일치는 오류(데이터 보존). 빌드 5종 PASS, 서버 62, Desktop 217/217. 앱: 기존 v1·신규·v0 복사본 마이그레이션·상위 버전 거부 확인. C6c 잔여 실장비는 사용자 결정으로 미검증 유지. 다음: C6d 검토 |
| 사용자 | **로컬 DB 표준 템플릿 PASS (11/24 21:05)** [결과](../reviews/claude/2026-11-24_local_db_template_result.md) — `feature/local-db-template` @ `4409ade`(← 01d1775) push. 코드로 생성한 스키마 전용 template.accdb(4테이블, 데이터 없음, SCHEMA_VERSION=1)를 `desktop/resources`에 Git 관리, 빌드 시 app\config 복사. 사용자 DB 덮어쓰기 없음(기존 설치 2행 유지·생성 시각 불변), 신규 설치·재실행 확인. 빌드 5종 PASS, 서버 62, Desktop 212/212. 검증 스크립트 해시 함수 오류는 사후 확인으로 보완. 다음: C6d 검토 |
| 사용자 | **C6c 실장비 부분 PASS (11/24 20:51)** [결과](../reviews/claude/2026-11-23_c6c_result.md) — `01d1775`. 앱에서 로그인·계획 전달·COM3 연결(conn=local)·INIT·START·수집(CH1~3 Good, TAG_ID 매핑)·STOP·해제 PASS. **미검증**: CH4 값 없음, 케이블 분리·자동 복구·재수집, 앱 가상 장치·오프라인 캐시. 서버 DEV_CONFIG 변경 안 함. 다음: template.accdb 표준화(별도 브랜치) |
| 사용자 | **C6b Client 계획 동기화 PASS (11/23 19:45)** [결과](../reviews/claude/2026-11-23_c6b_result.md) — C6a `2fe4dca` commit·push(`feature/c6a-terminal`), C6b `f915996` push(`feature/c6b-client`, 4파일 +753). 서버 수집 설정·data-map → DEVICE_PLAN_SYNC, 오프라인 캐시, PC별 connections.json, 파이프 E2E. 빌드 5종 PASS, 서버 62, Desktop 203/203. main·DB·WAR·Tomcat 무변경. 결정 대기: C6c(UI·TEMP TEST 정리), COM3 connections.json 작성 후 실장비 앱 검증 |
| 사용자 | **C6a Terminal 수집 엔진 PASS (11/18 22:06)** [결과](../reviews/claude/2026-11-18_c6a_result.md) — PC-B `feature/c6a-terminal`(기준 4915759, commit 없음), 9파일 +995/−236. 빌드 5종 PASS, 서버 62, Desktop 197/197(C6a 신규 8: 가상 GTEC 전체 주기·자동 재연결, 실제 파이프 E2E, 기존 가상 장치 회귀). Client·로그인 경로 무변경. 결정 대기: C6b(Client 계획 동기화·캐시) 진행 |
| 사용자 | **C6 조사·설계 (11/18)** [설계](../reviews/claude/2026-11-18_c6_design.md) — ① Desktop 수집 연결: Client(서버·키)→IPC→Terminal(Plan·Session) 3단계 C6a~c ② Tomcat 서비스: 설정 파일 방식 리허설 V-1~5 PASS, Jenkinsfile Stop/Start 서비스 분기 선행 필요, **setenv.bat 비밀 노출(Authenticated Users 수정 권한) 발견** ③ GTEC 10개 보완안(역할 정정·중복/미정의 사용안함, PROT 다국어 이름 오류) ④ 관리자 화면: 수집 설정·역할 필드 없음(API만), 저장 시 기존 값 유지. 실제 전환·DB 변경·코드 구현 없음, 결정 6건 대기 |
| 사용자 | **C5d Desktop 최종 실장비 검증 PASS (11/18 21:28)** [결과](../reviews/claude/2026-11-18_c5d_final_result.md) — admin 임시 재설정→최종 변경, Client `PCB-DESKTOP-01` 등록·키 발급(키는 client.json만), 키 인증 200/401/403, GTEC 서버설정·data-map 4채널 수신, 서버값 계획 16/16, COM3 INIT→START→수집(150 Good)→STOP→분리·재연결→자동 초기화→수집 재개 PASS(경고 0). 남은 결정: Desktop 앱에 CollectionPlan 수집 연결, Tomcat 서비스 등록, 역할 없는 GTEC 프로토콜 보완 |
| 사용자 | **11/18 상태 조사** [결과](../reviews/claude/2026-11-18_status_result.md) — 8081: 11/15 08:51 셧다운 명령·11/17 22:30 콘솔 종료로 중지 → 11/18 21:02 기존 WAR 재기동(숨김 실행), health 200. admin: PC-B에서 비밀번호 변경 이력 없음(초기 비밀번호, 실패 4회, 잠금 없음) → **로그인 불가로 Client 등록·GTEC 화면 미완료**. 결정 대기: 복구 A(초기 비밀번호로 웹 로그인→변경) 또는 B(DB 해시 임시 재설정, 승인 필요), Tomcat 서비스 등록 |
| 사용자 | **Jenkins 배포 정상화 (11/15 08:37)** — #3 SUCCESS(`4915759`, 테스트 62, health UP), 8081 홈페이지 로드 확인. #2는 JDK21 도구 미인식으로 실패 → 도구 설정 재저장 후 해소 [결과 4절](../reviews/claude/2026-11-14_c5c_deploy_result.md). 남은 일: Desktop Client 등록(승인 필요), 관리자 화면 확인 |
| 사용자 | **Jenkins `JU_TOMCAT_HOME` 설정 완료 (11/15 08:30)** — 전역 속성에 `C:\MyData\MyTool\tomcat\apache-tomcat-10.1.52` 저장·재확인. 남은 일: Desktop Client 등록(C5d 전, 승인 필요), 관리자 화면 확인 |
| 사용자 | **C5c 서버 배포 완료 (11/14 22:20)** [결과](../reviews/claude/2026-11-14_c5c_deploy_result.md) — main `fce5048`→`4915759` ff push, 8081 = c5d WAR(`EC80C07D…`), health UP·인증 401 경계·로그 오류 0·실DB 무변경. Jenkins 로그인 불가로 수동 배포(리허설 방식), 백업 `backup\c5c_deploy_20261114_220358`. **남은 일**: Jenkins `JU_TOMCAT_HOME` 설정(사용자 로그인 필요), Desktop Client 등록(C5d 전, 승인 필요), 관리자 화면 확인 |
| 사용자 | **C5c 서버 배포 사전 검증 조건부 PASS (11/14 19:53)** [결과](../reviews/claude/2026-11-14_c5c_deploy_precheck.md) · [체크리스트](../reviews/claude/2026-11-14_c5c_deploy_checklist.md) — 후보 `feature/collect-c5d`@`4915759`(C5c+D3, main ff 가능), 실DB 06·08 확인(해시 C5e 직후와 같음), 빌드 5종·서버 62·Desktop 189·실서버 회귀 59/59, 별도 Tomcat 배포→복구 리허설 PASS. 실WAR·main·실DB 무변경. **선행 조치**: Jenkins `JU_TOMCAT_HOME` 없음(이대로면 빌드 실패), 실DB Client 0건(배포 후 등록 필요), **8081 11/12부터 중지**(C5e 창 종료 추정). 결정 대기: 배포 대상 c5d, Jenkins 설정, 8081 재기동 시점 |
| 사용자 | **C5e 실제 DB 06→08 적용 완료 (11/12 21:30)** [결과](../reviews/claude/2026-11-12_c5e_result.md) — 사전 점검 6/6·백업·복원 확인·적용(65/145 ms)·사후 V-1~V-4 PASS, 실DB = 백업+06+08 기준과 동일. Tomcat(10/25 WAR 그대로) 기동, health·화면·장치 sync 정상, W-2 로그인 실패 400은 구버전 배포본 동작(DB 무관). 보고: 배포본이 sync/devices를 Client Key 없이 허용. **다음 승인 대기: C5c 서버 배포(D2)·main 병합** |
| 사용자 | **C5e 준비 PASS (11/12 21:10)** [결과](../reviews/claude/2026-11-12_c5e_prep_result.md) · [계획](../reviews/claude/2026-11-12_c5e_plan.md) — D1~D5 decisions 기록, regex 보완 `4915759`(서버 62·Desktop 189), collect-c5b/c5c/c5d **origin push**(main 그대로), 실DB 사전 점검 PASS·백업/복원/down 리허설 PASS, 실DB 무변경. **결정 대기: C5e 실행 승인, 06 함께 적용(Q1), 적용 시각(Q2)** |
| 사용자 | **C5d PASS (11/11 21:45)** [결과](../reviews/claude/2026-11-11_c5d_result.md) — PC-B `feature/collect-c5d` @ `33a6494` 로컬 commit(push 없음). Desktop 서버 설정 우선(서버→내장→기본, 출처·경고 기록) + data-map 매핑(CH<n> 호환 유지). 빌드 5종·서버 61/61·Desktop 189/189(가상 GTEC 전체 주기 포함)·실서버 59/59·**실장비 COM3 22/22 (서버 값만, 분리·재연결 포함)**. 실제 DB 무변경. 결정 요청: Java 전용 regex 저장 차단 여부, 내장 GTEC 설정 제거(C5-Q7). 다음: C5e(실제 DB 08) 승인 대기 |
| 사용자 | **C5c PASS (11/11 21:25)** [결과](../reviews/claude/2026-11-11_c5c_result.md) — PC-B `feature/collect-c5c` @ `6e744be` 로컬 commit(push 없음), 빌드 5종·서버 57/57·Desktop 176/176·실서버+C5c API 59/59, 실제 DB 무변경. Smart App Control 해제 후 재실행. 확인 요청 6건(§4). 다음: C5d 승인 대기 (GTEC COM3 연결 필요) |
| 사용자 | **C5b PASS 52/52 (11/02 22:25)** [결과](../reviews/claude/2026-11-02_c5b_result.md) — `feature/collect-c5b` @ `c8474c6` 로컬 commit(push 없음), migration 08 up/down/재실행·보존·논리삭제·제약조건 테스트 DB 사본에서 검증, 실제 DB 무변경, 빌드 5종·실서버 43/43 PASS. 확인 요청: 설계 차이 5건(§4). 다음: C5c 승인 대기 |
| 사용자 | **PC-B 전환 완료 (11/02 21:30)** [결과](../reviews/claude/2026-11-02_pcb_switch_result.md) — autocrlf=true, PC-B 미커밋 작업 백업 브랜치·패치 보존, juprovider `feature/collect-c5`@854da5c·juproject `feature/user-role-filter`@f0d5467 (PC-A 동일), 빌드 5종·서버 34·Desktop 175·실서버 43/43 PASS, GTEC COM3. 환경 재점검 FAIL 0 (WARN 8: 경로·범위·버전 차이, 동작 영향 없음). 다음: C5b 승인 대기 |
| 사용자 | **PC-A 포맷 준비 완료 (11/02)** [인수인계](../reviews/claude/2026-11-02_pca_handover.md) — 로컬 전용 브랜치 9개 origin push(main 제외), 미커밋 없음. PC-B 에서 `feature/collect-c5` @ `854da5c` 부터 계속. 다음: C5b 승인 대기 |
| 사용자 | **C5a PASS** [결과](../reviews/claude/2026-10-30_c5a_result.md) — `feature/collect-c5` @ `854da5c` = integration-1(14d1ab9) + collect-c4(66e9255) 로컬 merge, 충돌 2(해결), 서버 34/34·Desktop 175/175·실서버 회귀 43/43, DB 변경·push 없음. migration 순서 06→07→08 제안. 다음: C5b 승인 대기 |
| ChatGPT | **과거 소스 ZIP 조사 구조 검토**: [reviews/claude/2026-10-30_legacy-zip_survey.md](../reviews/claude/2026-10-30_legacy-zip_survey.md) — `backup\juprovider-backup.zip`(10-16, 823파일) 1개. 기능 7개 영역 비교, 재사용 후보 5개(모두 참조 후 재작성), 미사용 항목, 결정 L-Q1~Q5. 과거 기능은 모두 동작 미검증. 조사만(코드·DB 변경 없음) |
| 사용자 | **INT-1 PASS 인정 (10/28 09:59), 배포 보류 — 금요일(10/30) 17시 이후 G4(실제 DB 06)·G5(main push·Jenkins) 승인 단계**: [결과](../reviews/claude/2026-10-28_int1_result.md) · [배포 체크리스트](../reviews/claude/2026-10-28_deploy_checklist.md). `feature/integration-1` @ `14d1ab9` 로컬 유지, 제품 코드 추가 수정 중단, 8081 기존 상태 유지 |
| 사용자 | **WEB-02/03 결과 검토**: [reviews/claude/2026-10-28_web-02-03_result.md](../reviews/claude/2026-10-28_web-02-03_result.md) — `feature/web-01` 로컬 commit `60bc008` (← protocol-ref `1d1c1ab`, push 없음), 공개 홈 `/`·콘솔 `/console/**` 분리, 자동 54/54 + 브라우저(복귀 URL·로그아웃·조회자·비밀번호 변경 필수) PASS. clearable은 Action Contract v2 후속 과제 |
| 사용자 | **PR-3 최종 확인 PASS (FAIL 0, 코드 수정 없음)**: [reviews/claude/2026-10-28_pr3-final-check.md](../reviews/claude/2026-10-28_pr3-final-check.md) — API smoke 12/12, 권한·자동생성·패킷 교체·논리삭제/재사용·참조 409 전부 PASS. 결정 대기: 선택 텍스트 지우기 최소 수정안(6파일, 계약 v1 유지) |
| 사용자·ChatGPT | **SYSINFO-02 단계별 계획 + 보완 과제 A1~A5 검토·승인 (G1)**: [reviews/claude/2026-10-28_sysinfo-02_plan.md](../reviews/claude/2026-10-28_sysinfo-02_plan.md) — 서버 build-info·`/api/system/version`, migration 07 `ju_schema_version`(기존 이력 검증 후 기록), Desktop 공통 Version, 빈 template.accdb·client.sample.json, 통합 절차(I-1~I-7), 결정 S2-Q1~Q5. **제품 코드 수정 없음, 승인 대기** |
| 사용자·ChatGPT | **SEC-S1 결과 검토**: [reviews/claude/2026-10-28_sec-s1_result.md](../reviews/claude/2026-10-28_sec-s1_result.md) — `feature/sec-s1` 로컬 commit `4187280` (push 없음), 빌드 5종·테스트 9/9·smoke 25/25 |
| ChatGPT·사용자 | **SYSINFO-01 조사·설계안 검토**: [reviews/claude/2026-10-28_sysinfo-01_precheck.md](../reviews/claude/2026-10-28_sysinfo-01_precheck.md) — 최소 계약 S1~S7, 결정 요청 SI-Q1~Q6, 후속 항목 분리 (코드 수정 없음) |
| ChatGPT·사용자 | **PC-B 재현 검증 PASS 검토**: [reviews/claude/2026-10-27_pcb-protocol-ref_verify.md](../reviews/claude/2026-10-27_pcb-protocol-ref_verify.md) — 빌드 5종 PASS, 테스트 23/23, 06(1·2회·신규 설치 동일), HTTP smoke 64/64 + 보완 14/14 (PC-A와 차이 없음). 다음: PR-2 검토 결과에 따라 PR-3 또는 main 반영 판단. **main merge/push 금지 유지** |
| ChatGPT | PR-2 결과 검토: [result](../reviews/claude/2026-10-27_pr2-protocol-backend_result.md) (PC-A 빌드 5종, 테스트 23/23, HTTP smoke 58/58) |
| 사용자·ChatGPT | **PR-3 결과 검토**: [reviews/claude/2026-10-28_pr3-protocol-vue_result.md](../reviews/claude/2026-10-28_pr3-protocol-vue_result.md) — `feature/protocol-ref` 로컬 commit `1d1c1ab` (push 없음), 빌드 5종·테스트 23/23·API smoke·브라우저 smoke(관리자·조회자) PASS. 다음: SYSINFO-02 단계 구현 계획. PR-2 ChatGPT 검토 문서는 아직 없음 |
| 참고 | JU-1c 범위 밖 보고 항목: template.accdb의 이전 LOCAL_USER, DPAPI(D3), Terminal/IPC 인증(D8), `SyncDevicesToTerminalAsync` TEMP TEST 코드, `InitializeIpcAsync` 미사용, Updater Form1 |
| 사용자 | 운영 Desktop 사용 시 `desktop\app\config\client.json`의 ServerUrl을 18081 → `http://localhost:8081/juprovider/`로 변경 (키는 그대로 유효) |
| 사용자 | juproject `admin` 비밀번호 변경 → PC-A user-secrets `Seed:AdminPassword` 새 값으로 |
| 사용자·Claude | **저녁 PC-B 정리** (사용자 결정 10/28): ① 기존 작업 폴더의 10/25 이전 미커밋 변경 **모두 삭제** (juprovider `feature/ju-0-install` 40건, juproject `feature/sys-core-schema` 36건) → origin 기준으로 정렬 ② PC-A와 같은 환경: JDK/Maven `MyDev` 경로, vcpkg(`MyTool\vcpkg` + VCPKG_ROOT), JAVA_HOME·JU_WORKSPACE·JU_TOMCAT_HOME 등 환경변수 ③ Desktop `desktop\app\config\template.accdb` 배치 (아래 참고) ④ 검증 worktree `workspace_verify` 정리 여부 결정 |
| 참고 | PC-B 사용자 확인(10/28): 서버 정상. Desktop Client는 `config\template.accdb` 없음으로 실행 안 됨 → **환경 문제로 판단**. `desktop/app/`은 .gitignore 대상이라 template이 저장소에 없음 (PC-A에는 로컬 파일만 있음). 저녁 정리 때 PC-A 파일을 복사해 배치. 저장소에 template을 둘지(예: `desktop/resources/`)는 별도 결정 사항 |

## 현재 상태
| 저장소 | main | 실제 DB | Jenkins |
|---|---|---|---|
| juprovider | `fce5048` (JU-0A·0B·1A·1B·1C·1c Desktop) | 04·05 적용, admin 비밀번호 변경 완료, Client `PCA_DESKTOP01` 등록 | `juprovider-ai` #15 SUCCESS (Desktop은 Jenkins 대상 아님 → PC-A 로컬 빌드로 검증) |
| juproject | `68d610b` (SYS-01·SEC-01) | SYS-01 적용 | `juproject-ai` #4 SUCCESS |

| 미커밋 | 위치 | 상태 |
|---|---|---|
| PR-1 + PR-2 | **원격 브랜치 `feature/protocol-ref` @ `157635a`** (main 미반영) | PR-1 검토 PASS, PR-2 PC-A PASS + **PC-B 재현 PASS**, 검토 대기 |
| JU-0 + JU-1 (juprovider) | Claude 작업공간 stash (`feature/ju-0-install`) | 서버·Vue 부분은 재사용 완료. Desktop 로그인 코드는 없음 |
| SYS-0+1 (juproject) | Claude 작업공간 stash (`feature/sys-core-schema`) | SYS-01에 필요한 부분 재사용 완료 |

## 최근 확인
- 2026-11-02 21:36 PC-B 전환: 브랜치 복원·빌드·회귀 PASS, 환경 차이 4건(도구 설치) 사용자 조치 대기
- 2026-11-02 21:22 PC-B 전환 1단계 점검: 브랜치·커밋 누락 없음, PC-B 로컬 변경 juprovider 40·juproject 36(보존 필요), vcpkg 없음·autocrlf 미설정 → [보고](../reviews/claude/2026-11-02_pcb_switch_check.md), 2단계 승인 대기
- 2026-11-02 12:12 PC-A 포맷 대비: juprovider feature 브랜치 9개 push(9/9 확인, origin/main 불변), 미커밋·stash 없음
- 2026-11-12 21:10 C5e 준비: regex `4915759`, c5b/c5c/c5d push, 사전 점검·리허설 PASS
- 2026-11-11 21:45 C5d `33a6494` 로컬 commit, Desktop 189·서버 61·실서버 59·실장비 22 PASS
- 2026-11-11 21:25 C5c `6e744be` 로컬 commit, 59/59·176/176 PASS (SAC 해제 후)
- 2026-11-02 22:25 C5b `c8474c6` migration 08 (테스트 DB만), 52/52 PASS
- 2026-10-30 15:45 C5a merge `854da5c` (integration-1 + collect-c4), 회귀 43/43 PASS
- 2026-10-30 15:25 C4b `66e9255` 405 처리, 실서버 31/31 PASS. C5 설계 검토안 업로드
- 2026-10-30 15:05 C4 실서버 검증(테스트 DB 사본): 18/19 PASS, POST→500(기존 GlobalExceptionHandler), 실제 DB 무변경
- 2026-10-30 11:42 C4 로컬 commit `d3a560a` + 실장비 회귀 PASS (루틴 자동 2회, 재연결 후 150값)
- 2026-10-30 11:17 C3 실장비 최종 PASS: STOP 먼저 + 간격 200 ms → 재연결 후 150값, 원시 수신 정상, 144/144
- 2026-10-30 11:06 C3 실장비: 재연결 OK, 재연결 후 데이터 0 → 원인 명령 간격(0 ms 실패, 200 ms 성공), 코드 수정 없음
- 2026-10-30 10:52 C3 로컬 commit `ad9fda3` (M1–M6, S1–S7, D1–D8 + 세션 통합, 144/144)
- 2026-10-30 10:30 C2 실장비(COM6 GTEC) 확인 PASS: 장치확인 S{10,3}, 센서정보, 측정 50/50, 중지, 재열기. S{TEST}는 가상 전용(사용자 확인 10:33)
- 2026-10-30 10:05 C2 로컬 commit `332c229` (Transport 3종·LinkSupervisor·시뮬레이터, 테스트 109/109, 빌드 5종 PASS)
- 2026-10-26 ENV-0 · JU-0A · JU-0B · SYS-01 · SEC-01 완료 (상세: [2026-10-26.md](2026-10-26.md))
- 2026-10-30 09:30 C1 로컬 commit `bcbd6f5` (표현식·Framer·Parser, 테스트 63/63, 빌드 스크립트에 Desktop 테스트 추가)
- 2026-10-30 08:49 사용자: C0 조건부 승인, C0-Q1~Q8 채택 → C1 구현 준비안 업로드 (코드·DB 변경 없음, 구현은 별도 승인)
- 2026-10-30 08:45 사용자: 수집 경로 설계 조건부 승인·구현 보류, C0 공통 계약 보완 요청 → 09:10 C0 설계 업로드 (설계만)
- 2026-10-30 08:50 수집 경로 설계 업로드 (설계만, 코드·DB 변경 없음). 사용자 방향: 현재 소스 기준, Protocol→Device→Data 우선, Experiment Data 별도, Viewer·Designer 선택형
- 2026-10-30 08:20 과거 JuProvider 소스 ZIP 조사 업로드 (조사만). 과거 application.yml에 평문 기본 비밀번호 있음 → 값 기록 안 함, 메일 비밀번호 변경 여부 결정 요청
- 2026-10-27 09:34 실제 juprovider DB migration 05 적용 (백업 `C:\MyData\MyDev\backup\juprovider_20261027_0934_before_05.sql`)
- 2026-10-27 10:38 **JU-1 통합 검증 PASS**: Web admin 로그인·최초 비밀번호 변경·권한 메뉴 29개·장치조회, `PCA_DESKTOP01` Client 인증·Desktop 동기화
- 2026-10-27 10:45 **JU-1 완료**: juprovider main `03f636c..acac1fa` push, Jenkins `juprovider-ai` #14 SUCCESS (테스트 8/8, Health UP, 8081 인증 경계 확인) (상세: [2026-10-27.md](2026-10-27.md))
- 2026-10-27 11:15 JU-1c Desktop 사전 조사 업로드 (코드 수정 없음)
- 2026-10-27 11:31 **JU-1c Desktop 로컬 commit `fce5048`**: 빌드 5종 PASS, online/offline smoke 42/42 (서버 401·CLIENT_REJECTED fallback 금지 확인), 테스트 DB 삭제. 발견: template.accdb의 LOCAL_USER가 다른 구성 → 재생성 처리
- 2026-10-27 14:20 JU-1c Desktop 사용자 실기 검증 PASS
- 2026-10-27 14:27 **JU-1c Desktop 완료**: juprovider main `acac1fa..fce5048` push (ff), Jenkins `juprovider-ai` #15 SUCCESS (rev `fce5048`, 테스트 8/8, Health UP). Jenkins 파이프라인은 Core·Backend WAR만 빌드 — Desktop은 PC-A 로컬 빌드 5종·smoke 42/42로 검증
- 2026-10-27 15:05 Action 호출 구조 조사 업로드: 골격(MNU_ID+ACT_CD → HANDLER_ID → Registry) 구현됨, Handler 2/10, Protocol 메뉴(M02010100) Action 없음, MENU_CD 호출·실행 주체 전달·정합성 검사 미구현 (코드 수정 없음)
- 2026-10-27 15:40 Action 계약 설계안 업로드: 지금 확정할 최소 계약 C1~C7(MNU_CD+ACT_CD 키, Input/Output/Error 계약, 실행 맥락, 변경 규칙, Protocol Action 10개)과 미룰 것(Screen/Component/Event/Binding 저장, Draft/Publish/Version/Rollback, 계약 조회 API 등) 구분 (코드 수정 없음)
- 2026-10-27 16:10 결정 AC1~AC13 기록(A1~A10 + contractVersion, UNKNOWN_FIELD, 결정적 다국어 키, Designer 미구현), Protocol Reference 구현 계획 업로드 (코드 수정 없음)
- 2026-10-27 16:35 **PR-1 Action Contract Core 로컬 commit `02ab18c`**: 빌드 5종 PASS, 테스트 19/19, Action smoke 18/18. 기존 응답 변화: Handler 없음 400→501, 정의 없음 400→404, 매핑 없는 경로 500→404
- 2026-10-27 16:39 PR-1 검토 PASS, `02ab18c` 승인
- 2026-10-27 17:20 PR-2 구현 완료 (24 files: migration 06, seed, Protocol DAO/Service/Handler 10개 contractVersion 1, 출력 정규화). PC-A 연결이 끊겨 빌드·smoke 대기
- 2026-10-27 17:05 **PR-2 Protocol Backend 로컬 commit `157635a`**: 빌드 5종, 테스트 23/23, 06(1·2회·신규 설치 동일), HTTP smoke 58/58 — 원자성(GRP_CREATE·GRP_DELETE·CREATE 트리거 주입 rollback), GRP_DELETE 장치+실험 전체 선검사 409 무변경
- 2026-10-27 17:04 **PC-A 작업 종료**: `feature/protocol-ref`(`02ab18c`, `157635a`)를 원격에 브랜치로만 push. origin/main은 `fce5048` 그대로. 제품 코드 수정 중단, PC-B 검증 대기
- 2026-10-27 22:45 **PC-B 재현 검증 PASS** (`JUSAMUEL`, worktree `workspace_verify`): HEAD `157635a`·계보 확인, 환경 PASS 22/WARN 9/FAIL 1(vcpkg, 빌드 무관), 빌드 5종 PASS, 테스트 23/23, 06 재실행 무변경·신규 설치 동일, HTTP smoke 64/64 + Device GET·501 보완 14/14. 테스트 DB·프로세스 정리. 제품 코드 수정·push 없음
- 2026-10-28 08:14 SYSINFO-01 결정: S1~S7 승인, SI-Q1~Q6 (로컬 override 우선, Client PUT 차단, template 저장소화, ju_schema_version, Sync 응답 변경은 PR-3 이후, 순서 SEC-S1 → PR-3 → SYSINFO-02 → SYSINFO-03 → SYNC-01)
- 2026-10-28 08:25 **SEC-S1 로컬 commit `4187280`** (`feature/sec-s1` ← main): Client 체인 sync GET만 허용, Device PUT 제거, Desktop SaveDeviceAsync 제거. 빌드 5종, 테스트 9/9, smoke 25/25, 장치 정의 무변경. 남은 문제: Client 403 메시지 문구
- 2026-10-28 08:47 **PR-3 로컬 commit `1d1c1ab`** (`feature/protocol-ref`): ProtocolManagement.vue(Action v1만 사용), executeByCode, 권한 비트 버튼, 레거시 protocol 조회 API 제거. 브라우저 smoke: 필드 오류 표시(REQUIRED·INVALID_VALUE·DUPLICATE), 기본 프로토콜 자동생성, 409 무변경, 조회자 버튼 숨김·서버 403. 남은 문제: 선택 항목 비우기 불가(COALESCE)
- 2026-10-28 08:52 사용자 판단: PR-1 승인, PR-2 기능 PASS(최종 코드 검토 문서 없음), PR-3 조건부 승인, SEC-S1 통합 대기, main 금지 유지. 보완 과제 5건 + SYSINFO-02 계획 요청
- 2026-10-28 09:25 사용자: Protocol CRUD 완료 상태 유지, clearable은 Action Contract v2 설계 시 처리(후속). 새 작업 WEB-01 홈페이지/콘솔 분리
- 2026-10-28 09:47 18081 미리보기(web-01) 사용자 확인 OK
- 2026-10-28 09:59 사용자: INT-1 PASS 인정. 금요일 17시까지 통합 브랜치 유지·코드 수정 중단·06/main/Jenkins 금지·SYSINFO-02 보류. 배포 체크리스트 작성
- 2026-10-28 09:55 **INT-1 `feature/integration-1` @ `14d1ab9`** (로컬): web-01 + merge sec-s1(충돌 없음) + SEC-S1b 403 문구. 27/27, 회귀 75 PASS. 미리보기 서버·DB 정리
- 2026-10-28 09:41 **WEB-02/03 로컬 commit `60bc008`** (`feature/web-01`): Vue 7파일, 빌드 5종·테스트 23/23·Protocol CRUD 회귀 35/35·브라우저 인증 흐름 PASS
- 2026-10-28 09:18 PR-3 최종 확인 (`1d1c1ab`, PC-A): 빌드 5종, 테스트 23/23, API smoke 12/12, CRUD 최종 35항목 PASS. 수정 불필요 → commit 없음
- 2026-10-28 09:10 SYSINFO-02 계획 업로드 (A1 빈 문자열=지우기 계약, A2 PTL_CD 한계 기록, A3 403 문구 수정 계획, A4 smoke 재실행은 통합 검증에서, A5 통합·06 적용 절차) — 코드 수정 없음
- 2026-10-28 08:30 SYSINFO-01 사전 조사 업로드: 버전 정보 노출·스키마 버전 테이블 없음, Device 전체 동기화만(비활성 장치 로컬 잔존), 장치 설정 전역 1벌(ClientId 구분 없음), Client→서버 장치 PUT 경로 존재(미호출), template.accdb 저장소 없음 (코드 수정 없음)
- 2026-10-28 07:53 사용자: PC-B 서버 정상 확인, Client는 template.accdb 없음(환경 문제). 오늘은 PC-A 작업, PC-B는 저녁에 미커밋 삭제·환경 정렬
