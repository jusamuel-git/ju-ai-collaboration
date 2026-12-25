# JuAI Manager JUAI-0·1 완료, JUAI-2 V1 PASS (2026-12-25, Claude)

- 승인: BND-1 조건부 승인(12/25 12:11). 원본 기록은 비공개 `ju-ai-manager` `ops` 브랜치 `approvals/bundles/BND-1.json`에 있다(항목별 해시·조건). 이 공개 문서에는 요약만 적는다.
- 구현 기준: [architecture/JUAI_MANAGER.md](../../architecture/JUAI_MANAGER.md) v1.0과 비공개 저장소 `docs/DESIGN_NOTES.md`(보정 D1~D8).

## 결과
| 단계 | 결과 | 근거 |
|---|---|---|
| JUAI-0 R1 저장소 | 사용자가 생성(비공개) | `jusamuel-git/ju-ai-manager` |
| JUAI-0 A4 PC-B 준비 | PASS | `C:\MyData\JuAI\{src,ops,manager,runtime,work,trial}`, setup 10/10 |
| JUAI-0 A9 잠자기 끄기 | PASS | AC 대기·최대 절전 "안 함". 화면 끄기(15분)와 잠금은 유지. 원래 값은 첫 실행 로그에서 읽지 못함(언어 문제). 되돌리기: `juai-power.ps1 -Restore` (기본 30분) |
| JUAI-1 MVP | PASS | main `091b706`. 모듈 10개, 외부 패키지 0, 경고 0. 시험 34/34 PASS (클라우드 Linux·PC-B Windows 둘 다) |
| JUAI-2 **V1** 단독 실행 | **PASS** (수정 3회 후) | 시험 작업 TR-1·TR-2 둘 다 Done. 사람 개입 없이 tick 1회(126초)에 진행: TR-1 검토(Codex)·독립 검토(Claude), TR-2 지시(Codex) → 구현(Claude) → 빌드·시험(Manager) → 검토(Codex). 시험 저장소에 `feature/tr-1`·`feature/tr-2` push, main 무변경 |

## V1에서 발견해 고친 것
| # | 증상 | 원인 | 조치 |
|---|---|---|---|
| F1 | Codex가 "`.juai/task.md`를 읽을 수 없다"고 답함 | Windows read-only 샌드박스에서 Codex의 셸 명령이 **읽기까지 전부 차단**됨(B2 때는 파일을 읽지 않는 시험이라 드러나지 않음) | 지시 전문을 stdin으로 넘기고, 저장소 맥락(파일 목록·내용)과 diff·변경 파일 전문을 Manager가 지시에 넣음. 민감 파일(.env·prod 설정 등)은 제외 |
| F2 | Codex 0.1초 만에 exit 1 | 프롬프트 인자 `-` 형식을 이 버전이 받지 않음 | 짧은 프롬프트 인자 + stdin 전문 (B2에서 확인된 형식) |
| F3 | "input is not valid UTF-8" | 한글 Windows 기본 코드 페이지(CP949)로 stdin을 씀 | stdin을 UTF-8(BOM 없음)로. 시험 추가 |
| F4 | Claude 첫 구현 시도 Policy | `&&`로 묶은 명령이 허용 목록과 안 맞아 거부됨 → 2차 시도에서 스스로 고쳐 성공 | 지시에 "명령은 하나씩 실행" 추가 |

정상 동작을 확인한 장치: 권한 거부 감지(`permission_denials`)와 wip 보존, 같은 오류 2회 차단(Blocked), 실패 사유 알림, `juai retry`, 저널·상태·이력 기록, 연속 실패 상한.

## 사용량 (참고, 구독 요금제라 청구 아님)
- Claude 구현 1회: 약 0.13~0.23 USD 상당, 입력 약 17만 토큰(캐시 포함).
- Codex 검토: 약 1.4만 토큰, 4~13초.

## 남은 일 / 주의
- **Codex 검토가 매우 짧다**("no findings", 출력 11토큰). 판정 형식은 지키지만 검토 깊이는 낮을 수 있다. arch 이상은 Claude 독립 검토가 붙는다. V4 시험(TR-2의 엄격 기준)에서 다시 본다.
- **Codex가 저장소를 직접 읽지 못한다**(F1). 큰 저장소(JuProvider)는 맥락 상한(12만 자)에 걸린다. C6d에서는 변경 범위의 파일을 지시에 넣는 방식으로 쓴다. 근본 해결책(Windows 샌드박스 구성)은 G2 항목이라 필요하면 따로 승인을 받는다.
- 다음: V6·V7·V9~V12는 자동 시험으로 통과했다(Fake 주입). PC-B 실환경에서는 T1(임시 스케줄러)로 V2~V5·V8을 진행한다.
