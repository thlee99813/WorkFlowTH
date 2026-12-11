# Unity 게임잼

[팀 규칙](WorkFlowTH/Project/ProjectAgent.md)을 먼저 읽고, `WorkFlowTH/Local/LocalAgent.md`가 있으면 팀 규칙 안에서 적용한다. 개인 선호는 여기에만 기록한다.
Unity와 Git이 없어도 기획·아트·TODO를 진행한다. Unity 기본 버전은 6000.3.23f1이다. 기존 게임은 `ProjectSettings/ProjectVersion.txt`와 설치된 패키지를 따른다.
`.env`와 `.env.*`는 존재와 속성만 확인한다. 공유 예시는 `.env.example`에 둔다.

## 작업 전

첫 Unity 작업 전에 작업 폴더와 바로 아래에서 `Assets/`, `Packages/`, `ProjectSettings/ProjectVersion.txt`가 함께 있는 프로젝트를 찾는다. 여러 개면 지정한 대상을 쓰고, 모호할 때만 묻는다. Unity 경로는 선택한 프로젝트를 기준으로 해석한다.
해당 `Assets/`에 `WorkFlowTH.Lint.dll` 또는 `WorkFlowTH.Lint.dll.meta`가 없으면 작업 폴더에서 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\WorkFlowTH\ConnectUnity.ps1`을 실행한다. 하위 프로젝트는 `-Project "폴더명"`을 붙인다.
[Spec 색인](WorkFlowTH/Specs/Map.md)의 표가 비어 있고 초기 작성 기록이 없으면, 요청 작업 전에 [초기 Spec 작성](WorkFlowTH/Design/SystemSpec.md#초기-spec-작성)을 한 번 진행한다고 알리고 수행한다.

해당 색인에서 필요한 항목만 연다. 위치를 알면 바로 열고, 분류가 어려울 때만 [전체 색인](WorkFlowTH/Map.md)을 본다. 같은 작업에서 읽은 문서는 변경 시에만 다시 연다.

- 게임 소개·기획·TODO → [기획](WorkFlowTH/Planning/Map.md)
- 캐릭터·UI·픽셀 아트·도트화 → [아트](WorkFlowTH/Art/Map.md)
- Unity 구현·입력·씬·프리팹 → [설계](WorkFlowTH/Design/Map.md)
- C# 변경 → [설계](WorkFlowTH/Design/Map.md) · [수정 전후 진단](WorkFlowTH/Lint/Map.md)
- 시스템 변경 → [Spec 목록](WorkFlowTH/Specs/Map.md) · [작성·갱신](WorkFlowTH/Design/SystemSpec.md)
- 시안·초안 → [보관 위치](WorkFlowTH/Temp/Map.md)
- 브랜치 선택·커밋·병합·Push → [팀 Git 절차](.agents/skills/team-commit/SKILL.md)

Git 저장소에서는 구현 전 브랜치와 기존 변경을 확인한다. 지정한 대상과 씬 연결부터 살피고 기존 컴포넌트를 활용해 필요한 부분만 직접 수정한다. 플레이가 달라지는 미정 사항만 묻는다. 수정안만 요청하면 원인·위치·전후를 보여준다.

## 완료 확인

- 요청한 동작과 실제 결과가 일치하는지 확인한다.
- 변경의 영향을 받는 기존 기능이 정상 동작하는지 확인한다.
- C#을 변경하면 컴파일 오류와 새로 발생한 WTH 경고가 없어야 한다.
- 씬·프리팹을 변경하면 참조 누락과 연결 상태를 확인한다.
- 시스템 동작이 바뀌면 관련 Spec을 갱신한다.
- 확인하지 못한 항목은 완료로 처리하지 않고 미검증으로 보고한다.

## 작업 보고

- 한국어 반말로 결론부터 말한다.
- 작업 중 계획이나 수정 범위가 달라지면 이유와 영향을 알린다.
- **파일별 상대 경로**를 굵게 표시하고 그 아래에 변경점을 한 줄씩 나열한다.
- 변경 목록 뒤에 검증 결과와 남은 문제를 보고한다.
