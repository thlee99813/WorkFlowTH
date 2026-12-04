# WorkFlowTH

Windows에서 Unity 6000.3.23f1을 기준으로 사용하는 게임잼용 Codex 작업 지침이다. 게임 저장소에 설치하면 팀이 씬·프리팹 작업 방식, 시스템 Spec, 커밋 형식을 공유한다.

## 설치와 업데이트

기존 게임은 설치 후에도 `ProjectSettings/ProjectVersion.txt`에 기록된 Unity 버전을 사용한다.

설치한 게임 프로젝트에서 Codex는 구현 요청을 받으면 파일을 직접 수정한다. 변경안을 먼저 보려면 “수정안만 보여줘”라고 요청한다.

1. Git for Windows를 설치하고 게임 저장소 밖에 WorkFlowTH를 복제한다.
2. Git 작업 트리에 있는 Unity 프로젝트 폴더를 `Setup.bat` 위로 끌어 놓는다. 각 팀원은 자기 복제본에서 한 번 실행한다.
3. 팀원 한 명이 설치된 `AGENTS.md`, `.agents/`, `.codex/`, `WorkFlowTH/`의 공유 파일과 린터 DLL·메타 파일을 게임 저장소에 커밋한다. 개인 지침은 Git에서 제외된 `WorkFlowTH/Local/LocalAgent.md`에 둔다.
4. Codex에서 Unity 프로젝트를 열고 프로젝트를 신뢰한다. CLI의 `/hooks` 또는 데스크톱의 설정 → Hooks에서 새 Hook을 검토하고 신뢰한다.

업데이트는 배포 저장소에서 `git pull --ff-only` 후 Setup을 다시 실행한다. 최초 배포본(`1a74ce3`)부터 main에 배포한 원본 파일을 업데이트 대상으로 지원한다. 팀이 수정한 파일과 충돌하면 교체 전에 멈추고 경로를 표시한다. 기존 `.codex/hooks.json`에는 환경 파일 보호 Hook을 한 번만 추가한다. 게임별 팀 규칙과 팀 TODO, Spec 색인은 처음 설치할 때만 만든다. 기존 개인 파일은 보존한다.

게임별 팀 규칙은 [ProjectAgent.md](ProjectFiles/WorkFlowTH/Project/ProjectAgent.md)에 적고 게임 저장소에 커밋한다. 배포용 `AGENTS.md`를 이미 편집했다면 게임별 규칙을 `WorkFlowTH/Project/ProjectAgent.md`에 옮긴다. 옮긴 내용을 확인하고 `AGENTS.md`를 해당 버전의 원본으로 되돌린 뒤 Setup을 실행한다.

## 게임 설명으로 시작하기

1. 설치한 게임 프로젝트에서 “우리가 만드는 게임은 …”처럼 자유롭게 설명한다. [팀 TODO 스킬](ProjectFiles/.agents/skills/team-todo/SKILL.md)이 한 번에 2~3개씩 핵심 질문을 좁힌다.
2. 한 판의 범위와 담당자를 정하면 기획 문서와 [팀 TODO](ProjectFiles/WorkFlowTH/Project/TODO.md)에 기능별 세부 작업, 시작 전 질문, 완료 조건을 기록한다. 게임 저장소에 팀과 공유한다.
3. “○○ 작업 시작하자”라고 하면 남은 세부 질문에 답한 뒤 해당 작업을 구현하고 검증한다. “뭐 남았지?”로 진행 상황을 확인한다.

## 작업 흐름

- [문서 색인](ProjectFiles/WorkFlowTH/Map.md)에서 필요한 Unity 지침만 연다. 씬·프리팹 작업에는 [Unity Skill](ProjectFiles/.agents/skills/unity-scene-feature/SKILL.md), 브랜치 선택과 커밋·병합에는 [팀 Git 스킬](ProjectFiles/.agents/skills/team-commit/SKILL.md)을 사용한다.
- 시스템 동작이 바뀌면 게임의 Spec을 갱신한다. 시안은 `WorkFlowTH/Temp/`, 개인 작업물은 `WorkFlowTH/Local/Temp/`에 둔다.
- Unity가 컴파일할 때 [린터 규칙](ProjectFiles/WorkFlowTH/Lint/Map.md)에 따라 경고를 표시한다. Git 훅은 Unity를 실행하지 않는다.

## 팀 Git 작업

- 일반 작업은 `main`에서 진행한다. 실험이나 여러 기능에 영향을 주는 구조 변경은 짧게 쓸 작업 브랜치로 분리한다.
- “커밋해줘”는 Fetch → Commit → Pull(Merge) → 검증 → 원격 `main` Push까지 포함한다. 임시 브랜치는 최신 `main`에 병합한다. Rebase와 강제 Push는 금지한다.
- 충돌하면 양쪽의 동작과 영향을 설명하고 사용자가 선택한 결과를 반영한다. “메시지만 작성해줘”는 초안만, “로컬 커밋만 해줘”는 로컬 커밋까지 진행한다.

## 환경 파일 보호

Codex가 패치를 적용하기 전에 추가·수정·삭제·이동 경로를 검사한다. `.env`, `.env.local` 등은 차단하고 정확히 `.env.example`인 샘플 파일은 허용한다. 셸 명령에 보호 대상 경로가 직접 나타나면 존재와 속성을 확인하는 단독 `Test-Path`, `Get-Item`만 허용한다. `cat`, `type`, `Get-Content` 등으로 내용을 읽는 요청은 차단한다. Hook 자체는 파일 내용과 명령을 기록하지 않는다.

이 Hook은 신뢰한 프로젝트의 Codex 편집·셸 도구에 적용된다. 동적으로 조합한 셸 경로, 별도 프로그램·외부 편집기와 모든 MCP 쓰기까지 통제하려면 운영체제나 샌드박스의 파일 권한을 사용한다. [Codex Hook 동작 범위](https://developers.openai.com/codex/hooks/)

## 린터 배포

유지보수자는 `dotnet build Linter/WorkFlowTH.Lint.csproj -c Release` 후 `Linter/bin/Release/netstandard2.0/WorkFlowTH.Lint.dll`을 `ProjectFiles/Assets/`에 복사한다. 배포 DLL의 `.meta`와 GUID는 유지한다.

## 지침 수정

1. 실제 요청과 잘못된 첫 행동 또는 결과를 한 줄로 적는다.
2. 같은 실수를 막을 조건과 행동을 짧게 쓴다. 게임에만 해당하는 규칙은 그 게임의 `ProjectAgent.md`에 둔다.
3. 같은 모델과 프로젝트 상태에서 새 대화 두 개에 같은 요청을 준다. 기존 지침과 변경 지침의 첫 행동, 수정 범위, 플레이 결과, 검증 누락을 비교한다.
4. 문제가 개선되고 관련 없는 작업이 늘지 않으면 반영한다. 공유 파일을 바꾸거나 통합할 때는 이전 원본의 해시를 `PreviousRelease.json`에 보존하고 기존 설치본의 업데이트와 재설치를 확인한다.
