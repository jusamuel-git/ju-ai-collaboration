# 유효한 결정 (2026-10-27 기준)

날짜별 원문은 같은 폴더의 `YYYY-MM-DD_*.md`. 바뀐 결정은 여기서 고치고 원문은 남긴다.

## 협업·운영
| # | 결정 | 일자 |
|---|---|---|
| O1 | 진행 순서: Claude 조사 → ChatGPT 설계 → Claude 역검토 → 사용자 결정 → Claude 구현·로컬 빌드 → ChatGPT diff 검토 → 사용자 commit/push → Jenkins main 확인 | 10/24, 10/26 |
| O2 | 제품 저장소 commit/push는 사용자. 협업 저장소(ju-ai-collaboration)는 Claude가 직접 commit/push | 10/26 |
| O3 | Jenkins는 `main` 최종 검증용. Job 구조는 바꾸지 않는다. 미커밋 변경은 PC-A 로컬 빌드로 검증 | 10/26 |
| O4 | 기준 개발 PC = PC-A `DESKTOP-CE5BGKK`. PC-B는 PC-A에 맞춘다. PC-A Tool은 옮기지 않는다 | 10/26 |
| O5 | 개발자 환경변수는 User 범위 기본. Jenkins(LocalSystem) 환경은 분리. cache 공유하지 않음 | 10/26 |
| O6 | Node/CMake는 설치형 유지. MariaDB 데이터 위치는 PC별 허용 | 10/26 |
| O7 | 비밀 값은 Git·문서·patch·zip에 넣지 않는다 | 10/23~ |
| O8 | PC-B에 Claude Code 설치 허용 (화면 클릭 실행은 비상용) | 12/23 |
| O9 | Jenkins feature 브랜치 CI는 나중에. 확인에 꼭 필요하면 추가 가능 | 12/23 |
| O10 | 관리자 계정은 목적별로 세분 (운영 admin·개인 계정은 사용자만, 시험 DB 전용 t_ 계정은 AI 사용) — 계정 체계: [설계 §5](../reviews/claude/2026-12-23_collab_state_design.md) | 12/23 |
| O11 | 개발 Tomcat 상시 구동은 2월 서버 도입(회사 솔루션 오픈) 때 | 12/23 |
| O12 | 결정은 권장안과 함께 제시하고, 일정 시간이 지나면 권장안으로 진행 (되돌릴 수 있고 G2 가 아닌 것만). 판단 근거는 `worklog/state.yaml` | 12/23 |
| O13 | 대기 시간·위험 등급 판단은 ChatGPT 가 정한다. 사용자 작업이 진행을 막으면 사용자가 ChatGPT 에 맡기고, 이후 협업 규칙대로 진행. G2 는 사용자 승인 유지 | 12/23 |
| O14 | 실행 환경 전환: 적응 기간에는 브라우저·데스크톱(ChatGPT, Claude)으로 진행하고, 전체 루틴이 PC-B VS Code 의 Codex·Claude Code 에서 돌아가는 것이 확인되면 그곳에서 직접 진행. 데스크톱 앱은 이후 원격 확인용 | 12/25 |
| O15 | AI 역할: Codex 는 읽기 전용(설계·지시·코드 검토), Claude Code 는 구현. Codex 쓰기 모드(Windows 샌드박스 구성)와 Codex CLI 별도 설치는 하지 않음 (B1·B2 결과 승인) | 12/25 |
| O16 | 재부팅·로그아웃 상태 실행은 후속 단계(2월 서버 도입 때 검토). 현재 범위는 로그온 + 화면 잠금 상태 무인 실행 | 12/25 |
| O17 | JuAI Manager 는 ASDP JuProvider 제품군의 **독립 실행 제품** (별도 비공개 저장소 `ju-ai-manager`, JuProvider 런타임 비의존, C# .NET 10). 기준 설계 [architecture/JUAI_MANAGER.md](../architecture/JUAI_MANAGER.md) v1.0 (v0.1~v0.3 통합) | 12/25 |
| O18 | 웹 UI·다중 서버·상용 제품화는 후속 단계 (MVP 범위 밖) | 12/25 |
| O19 | 진행 순서: 묶음 승인 BND-1 → MVP 구현 → V1~V12 검증 → 정식 등록 → **JuProvider C6d 자동 개발에 즉시 적용** | 12/25 |
| O20 | 권한: Codex·AI CLI 는 push 하지 않고 Manager 만 push. 실DB 접속 정보는 Manager·AI 어디에도 두지 않음. 프로젝트 설정·AI 어댑터는 코드 밖 설정/플러그인 구조 | 12/25 |
| O21 | **BND-1 조건부 승인** (12/25 12:11): v1.0 기준 JUAI-0~3 순차 진행, 단계 완료 조건 충족 시 **자동으로 다음 단계** (G2·해결 불가만 사용자). A8 은 비공개 정보 노출 방지·예약 실행 가능 확인 후, A10 은 V1~V12·권한 격리 PASS 후. 화면 잠금 유지·최소 권한·시험 DB 분리·제품 main 보호. Manager 토큰·승인 기록·비공개 소스·로그는 AI·공개 저장소에 노출 금지 → 승인 원본 기록은 비공개 ops 브랜치(`approvals/bundles/BND-1.json`, 항목별 해시). 시험 DB 는 C6d-2 검증 전 준비. MVP 검증 후 C6d 즉시 적용 | 12/25 |

## 아키텍처 (v1.2 기준 + 사용자 결정)
| # | 결정 | 일자 |
|---|---|---|
| A1 | SYS(JuProject) → JU(JuProvider) 단방향·선택적 연동. JU는 SYS 없이 독립 실행. DB 공유 없음 | 10/25 |
| A2 | JU에 Site 계층 유지: 레벨 1 site = 부서 상위, 하위 레벨 = 장치 위치 (JU 자체 모델, 설계 필요) | 10/25 |
| A3 | JU 권한은 `ju_auth.AUTH_ATTR` JSON 유지. 항목 = 메뉴코드(9) + 16진 2자리 비트. 9자리 = 메뉴 표시만 | 10/25 |
| A4 | 비트 단위 = 메뉴 Action 종류 공통코드 MACT의 `COM_VAL` (조회 01, 등록 02, 수정 04, 삭제 08, 실행 10, 내보내기 20) | 10/25 |
| A5 | 기존 9자리 AUTH_ATTR는 11자리로 변환 (어드민 FF, 그 외 01) | 10/25 |
| A6 | 비 ADMIN 권한은 조회 중심 유지. 각 도메인 Phase에서 확정 | 10/26 |
| A7 | JU Web 인증 = JWT (`spring-boot-starter-oauth2-resource-server`) | 10/25 |
| A8 | Desktop = Client 인증(관리자 API 발급 키, 해시 저장)과 User 인증 분리. 오프라인: 이전 정상 로그인 사용자가 있으면 통과, 없으면 불가 (UI는 JU-1c) | 10/25, 10/26 |
| A9 | JU 초기 admin: seed 기본 비밀번호 + 첫 로그인 변경 강제 | 10/25 |
| A10 | `JU_JWT_SECRET` 미설정 시 운영/일반은 기동 실패, 개발 profile에만 fallback (구현 수정 필요) | 10/26 |
| A11 | SYS-0과 SYS-1 한 번에. 범위 = DB + 기존 기능 전환. 기존 ADMIN/USER 데이터 보존 이전 | 10/25, 10/26 |
| A12 | 장치 유형 코드(DEVI) 시드 정정은 JU-0에서 | 10/25 |
| A13 | Desktop offline 실험 수집 범위는 JU-6에서 결정 | 10/25 |

## 승인 대기
- `global.json` (SDK 10.0.400, latestPatch) — 두 제품 저장소
- Jenkinsfile Tomcat 경로 → `JU_TOMCAT_HOME`, 포트 → `HTTP_PORT`
- 제품 저장소 `AI_COLLABORATION.md`를 이 저장소를 가리키는 안내로 바꾸는 것
- 재설계 요청서의 A~K 항목

## JU-1c Desktop (2026-10-27 11:13 사용자 승인, 근거: [precheck](../reviews/claude/2026-10-27_ju-1c-desktop_precheck.md))
| # | 결정 | 일자 |
|---|---|---|
| D1 | offline 검증자 = PBKDF2-SHA256(반복 210,000, 사용자별 salt) 문자열을 `LOCAL_USER.OFFLINE_TOKEN`에 저장. 서버 비밀번호 평문·서버 해시 로컬 저장 금지. 기본 라이브러리만 사용 | 10/27 |
| D2 | offline 유효기간 = 마지막 온라인 인증 후 7일 (`EXPIRE_DT`, Desktop 상수) | 10/27 |
| D3 | DPAPI 암호화(`OFFLINE_TOKEN`·`client.json`)는 이번 단계 제외 | 10/27 |
| D4 | `passwordChangeRequired=true`면 Desktop 로그인 거부 + 웹 변경 안내, offline credential 저장 안 함 | 10/27 |
| D5 | offline 연속 5회 실패 시 해당 사용자 offline 잠금, 온라인 로그인 성공 시 해제. **`LOCAL_USER`에 실패횟수·잠금 컬럼 추가** (`LOCAL_SYNC_STATE` 사용 안 함) | 10/27 |
| D6 | Client 키 거부(401/403) = CLIENT_REJECTED → 로그인 차단. **서버 401(사용자 인증 실패)과 CLIENT_REJECTED는 offline fallback 금지**. offline은 연결 실패·타임아웃·5xx일 때만 | 10/27 |
| D7 | 로그아웃 → 로그인 폼 복귀, 토큰은 메모리에서만 보관·폐기 | 10/27 |
| D8 | Terminal/IPC 인증은 이번 단계 제외 | 10/27 |

## Action 계약 / Designer 방향 (2026-10-27 15:54 사용자 승인, 근거: [design](../reviews/claude/2026-10-27_action-contract_designer_design.md))
| # | 결정 | 일자 |
|---|---|---|
| AC1 | Action 공개 키 = `MNU_CD + ACT_CD`, `POST /api/action/{mnuCd}/{actCd}` 추가 (기존 menuId 경로는 Device 호환용 유지) | 10/27 |
| AC2 | Action은 leaf 메뉴 소속, 권한은 호출 대상 메뉴 기준 | 10/27 |
| AC3 | Input 계약은 Handler 코드에 선언, 서버가 실행 전 검증 (형 8종: string·integer·decimal·boolean·datetime·code·object·list) | 10/27 |
| AC4 | Output kind 4종 고정: `list={items,total}` · `record` · `key`(자연키) · `none` | 10/27 |
| AC5 | 응답 봉투에 `code`, `errors[]` 추가 (기존 success/data/message 유지). 400 VALIDATION · 401 · 403 · 404 NOT_FOUND · 409 CONFLICT · 501 NOT_IMPLEMENTED | 10/27 |
| AC6 | `ActionRequest`에 실행 주체·langCd·requestId. 쓰기 Action 1건 = 트랜잭션 1건 | 10/27 |
| AC7 | 기동 시 DB HANDLER_ID ↔ 코드 불일치는 WARN, 호출 시 501 | 10/27 |
| AC8 | Protocol Action 10개(`M02010100`: GRP_SEARCH/GET/CREATE/UPDATE/DELETE, SEARCH/GET/CREATE/UPDATE/DELETE), 패킷은 프로토콜 하위 목록, 논리 삭제, 사용 중이면 409 | 10/27 |
| AC9 | 다국어 키는 **도메인+자연키+필드 결정적 규칙** (예: `PROTOCOL_GROUP.{ptlGrpCd}.NM`, `PROTOCOL.{ptlGrpCd}.{ptlCd}.NM`) — 기존 seed 키와 동일 형식 | 10/27 |
| AC10 | `/api/core/protocol*` 조회 경로는 Protocol 화면 전환 후 제거 | 10/27 |
| AC11 | 계약에 `contractVersion` 포함. 같은 업무 계약의 진화는 version으로 관리, **업무 의미가 달라질 때만 새 ACT_CD**. 실제 Publish/version 관리는 Designer 단계 | 10/27 |
| AC12 | Input 계약에 선언되지 않은 필드는 `400 VALIDATION / UNKNOWN_FIELD` (중첩 object·list 원소 포함) | 10/27 |
| AC13 | Designer·Renderer·Publish(Screen/Component/Event/Binding, Draft/Publish/Version/Rollback)는 구현하지 않음 — 이후 단계 | 10/27 |

## Protocol Reference 세부 (2026-10-27 16:02 사용자 승인)
| # | 결정 | 일자 |
|---|---|---|
| PR-Q1 | GRP_CREATE 시 기본 Protocol `{그룹}0000` 자동 생성 — **같은 Transaction** | 10/27 |
| PR-Q2 | `PTL_CD` 형식 강제하지 않음 (길이만 검사) | 10/27 |
| PR-Q3 | GRP_DELETE는 하위 Protocol·Packet 함께 논리 삭제 — **같은 Transaction**. 삭제 전 Device 참조 + 하위 Protocol의 Experiment 참조를 **전체 선검사**, 하나라도 사용 중이면 409로 전체 rollback | 10/27 |
| PR-Q4 | `PTL_VAL` 편집 허용 | 10/27 |
| PR-Q5 | 비관리자 `M02010100` = `01`(조회만) 유지 | 10/27 |
| PR-E1 | 정의 없는 Action = 404, DB Action 존재 + Handler 없음 = 501 (두 경로 모두) | 10/27 |

## 기록된 한계 (2026-10-28)
| # | 내용 | 처리 |
|---|---|---|
| PR-L1 | 실험 참조(`ju_experiment_data_group.START/PAUSE/STOP_PTL_CD`)에 그룹코드가 없어 GRP_DELETE·DELETE의 실험 참조 검사는 PTL_CD만 비교. 다른 그룹의 같은 코드가 쓰이면 삭제가 막힘(안전 쪽 오판). 잘못 삭제되는 경우는 없음 | 실험관리 단계에서 결정 (그룹코드 추가 / PTL_CD 전역 고유 / 장치로 추론) |
| PR-L2 | Protocol UPDATE에서 선택 텍스트를 비울 수 없음 (빈 문자열=미입력, COALESCE) | **Action Contract v2 설계 시 처리 (사용자 10/28 09:25)**. 금요일까지 구현 안 함 |

## C5 수집 설정 (2026-11-11 ~ 11-12 사용자 승인)
| # | 결정 | 일자 |
|---|---|---|
| C5-A1 | C5c 확인 요청 6건 승인 (ChatGPT 검토 조건대로): Action 계약 v1 유지 + 선택 필드 추가 / 역할 없는 프로토콜은 연계 검사 안 함 / 변경 없는 `ptlVal`·같은 순번 `packetExpr`·`parseRule`은 형식 검사 생략 (그 외 필드는 매번 검사) / INIT_ROUTINE 참조 보호(삭제 409, RX_STREAM 변경 400) / C5c 서버는 08 적용 DB 필요 / regex 차이는 공통 벡터로 관리 | 11/11 |
| C5-A2 | Desktop 수집 계획 우선순위 = **서버 → 내장(또는 지정) 설정 → 기본값**, 출처(`Sources`)·누락 경고 기록. 채널 매핑은 data-map 우선, 행이 없으면 `TAG_ID=CH<n>` 임시 호환 | 11/11 |
| D1 | **C5e 실제 DB 적용**: 11/12 21:27 최종 승인, 06 함께 적용(Q1·G4). **11/12 21:30 06 → 08 실제 DB 적용 완료** (백업 `c5e_20261112_213009`, 사후 검증 PASS) [결과](../reviews/claude/2026-11-12_c5e_result.md) | 11/12 |
| D2 | 배포 순서 = C5e(실제 DB 08) → C5c 서버 → C5d Desktop. 서버 배포·main 병합은 별도 승인. **11/14 C5c 서버 배포 완료**: main=`4915759`(c5d, D3 포함), 8081 수동 배포 [결과](../reviews/claude/2026-11-14_c5c_deploy_result.md) | 11/12 |
| D3 | 응답 판정 regex는 Desktop(.NET)에서만 실행 → 서버 저장 검사에서 **Java 전용·의미가 다른 문법 거부** (공통 벡터 `rule_vectors.json`: 서버 허용 = .NET 해석 가능 보장) | 11/12 |
| D4 | Desktop 내장 GTEC 설정은 **당분간 유지** (서버 값 없을 때만 쓰는 대체값). C5e 실DB 적용과 실장비 재확인 후 제거 여부 결정 (C5-Q7) | 11/12 |
| D5 | 제품 `feature/collect-c5b`·`c5c`·`c5d` 원격 push 허용 (**main 제외**) | 11/12 |
