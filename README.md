# WorkFlowTH

Windows Unity 게임잼용 Codex 작업 지침이다. 게임 저장소에 설치하면 팀이 씬·프리팹 작업 방식, 시스템 Spec, 커밋 형식을 공유한다.

## 설치와 업데이트

설치한 게임 프로젝트에서 Codex는 구현 요청을 받으면 파일을 직접 수정한다. 변경안을 먼저 보려면 “수정안만 보여줘”라고 요청한다.

1. Git for Windows를 설치하고 게임 저장소 밖에 WorkFlowTH를 복제한다.
2. Git 작업 트리에 있는 Unity 프로젝트 폴더를 `Setup.bat` 위로 끌어 놓는다. 각 팀원은 자기 복제본에서 한 번 실행한다.
3. 팀원 한 명이 설치된 `AGENTS.md`, `.agents/`, `.codex/`, `WorkFlowTH/`의 공유 파일과 린터 DLL·메타 파일을 게임 저장소에 커밋한다. 개인 지침은 Git에서 제외된 `WorkFlowTH/Local/LocalAgent.md`에 둔다.
4. Codex에서 Unity 프로젝트를 열고 프로젝트를 신뢰한다. CLI의 `/hooks` 또는 데스크톱의 설정 → Hooks에서 새 Hook을 검토하고 신뢰한다.

업데이트는 배포 저장소에서 `git pull --ff-only` 후 Setup을 다시 실행한다. 최초 배포본(`1a74ce3`)부터 main에 배포한 원본 파일을 업데이트 대상으로 지원한다. 팀이 수정한 파일과 충돌하면 교체 전에 멈추고 경로를 표시한다. 기존 `.codex/hooks.json`에는 환경 파일 보호 Hook을 한 번만 추가한다. 게임별 Spec 색인과 개인 파일은 보존한다.

## 작업 흐름

- [문서 색인](ProjectFiles/WorkFlowTH/Map.md)에서 필요한 Unity 지침만 연다. 씬·프리팹 작업에는 [Unity Skill](ProjectFiles/.agents/skills/unity-scene-feature/SKILL.md), 커밋 요청에는 [팀 커밋 Skill](ProjectFiles/.agents/skills/team-commit/SKILL.md)을 사용한다.
- 시스템 동작이 바뀌면 게임의 Spec을 갱신한다. 시안은 `WorkFlowTH/Temp/`, 개인 작업물은 `WorkFlowTH/Local/Temp/`에 둔다.
- Unity가 컴파일할 때 [린터 규칙](ProjectFiles/WorkFlowTH/Lint/Map.md)에 따라 경고를 표시한다. Git 커밋 시 Unity를 호출하지 않는다.

## 환경 파일 보호

Codex가 패치를 적용하기 전에 추가·수정·삭제·이동 경로를 검사한다. `.env`, `.env.local` 등은 차단하고 정확히 `.env.example`인 샘플 파일은 허용한다. 셸 명령에 보호 대상 경로가 직접 나타나면 단순 조회만 통과시킨다. 파일 내용이나 입력 명령을 로그에 남기지 않는다.

이 Hook은 신뢰한 프로젝트의 Codex 편집·셸 도구에 적용된다. 동적으로 조합한 셸 경로, 별도 프로그램·외부 편집기와 모든 MCP 쓰기까지 통제하려면 운영체제나 샌드박스의 파일 권한을 사용한다. [Codex Hook 동작 범위](https://developers.openai.com/codex/hooks/)

## 린터 배포

유지보수자는 `dotnet build Linter/WorkFlowTH.Lint.csproj -c Release` 후 `Linter/bin/Release/netstandard2.0/WorkFlowTH.Lint.dll`을 `ProjectFiles/Assets/`에 복사한다. 배포 DLL의 `.meta`와 GUID는 유지한다.
