# WorkFlowTH

Unity 게임잼에서 팀 공통 지침과 개인 지침을 함께 쓰기 위한 Windows용 Codex 설치 도구다.

## 설치

1. Git for Windows를 설치한다. 게임 저장소 밖에 WorkFlowTH 저장소를 복제하거나 배포 파일 전체를 내려받는다.
2. 각 팀원은 Unity 프로젝트 폴더를 `Setup.bat` 위로 끌어 놓는다. 배치 파일을 더블클릭한 뒤 경로를 입력해도 된다. 대상 폴더는 Git 작업 트리 안에 있어야 하며 `Assets`, `Packages`, `ProjectSettings/ProjectVersion.txt`를 포함해야 한다.
3. 팀원 한 명이 설치된 `AGENTS.md`, `WorkFlowTH/`의 공유 문서, 프로젝트 스킬, `Assets/WorkFlowTH.Lint.dll`과 해당 `.meta` 파일을 게임 저장소에 커밋한다. 개인 폴더를 설정하려면 각자 복제본마다 설치기를 한 번 실행한다.
4. Codex에서 Unity 프로젝트 루트를 열고 새 채팅을 시작한다.

터미널에서 실행할 때는 `.\Setup.bat "D:\Games\Jam Game"`처럼 경로를 지정한다. 설치기는 Windows PowerShell과 Git을 사용한다. Unity 프로젝트가 Git 저장소의 하위 폴더에 있어도 설치할 수 있다.

## 설치한 뒤 요청하는 법

| 요청 예시 | 기대하는 결과 |
| --- | --- |
| “전투 씬에서 플레이어가 A/D 키로 좌우 이동하게 구현해줘.” | 해당 씬과 캐릭터의 연결을 찾아 직접 수정한다. 바뀐 파일과 수정 전후를 보여준다. |
| “이동 입력을 어디에 연결할지 수정안만 보여줘.” | 관련 코드와 프리팹을 읽고 변경 위치와 수정안을 설명한다. |
| “앞으로는 작업 보고에서 결과를 먼저 보여줘.” | 팀 규칙 안에서 적용할 개인 선호를 이 PC의 `LocalAgent.md`에 기록한다. |
| “이번 변경의 커밋 메시지만 써줘.” | 팀 커밋 형식에 맞춰 제목과 본문의 초안을 보여준다. |

## 구성

- [팀 공통 지침](ProjectFiles/AGENTS.md)에서 작업 방식과 개인 지침의 적용 범위를 확인한다.
- [문서 색인](ProjectFiles/WorkFlowTH/Map.md)에서 작업에 필요한 설계 문서와 자료 폴더를 찾는다.
- Unity가 스크립트를 컴파일하면 [린트 규칙](ProjectFiles/WorkFlowTH/Lint/Map.md)에 따라 경고를 표시한다. 팀원은 배포된 DLL을 그대로 사용한다.
- 설치기는 Git이 개인 폴더를 제외하는지 확인한 뒤 각 PC에 `WorkFlowTH/Local/LocalAgent.md`와 `WorkFlowTH/Local/Temp/`를 만든다.
- 팀원과 공유할 자료는 `WorkFlowTH/Temp/`에 두고 필요한 파일을 커밋한다. 재설치해도 공유·개인 자료 폴더의 파일은 그대로 보존된다.

## 구 입력 커밋 Hook

각 팀원은 Setup을 실행해 해당 복제본의 Git pre-commit을 활성화한다. C#을 스테이징하면 프로젝트 버전의 Unity Editor에 포함된 Roslyn으로 구 입력 API의 새 사용을 검사한다. Unity 창을 띄우지 않는다. Hub 기본 경로 외에 설치했다면 환경 변수 `WORKFLOWTH_UNITY_DATA`를 해당 에디터의 `Editor/Data` 절대 경로로 지정한다. Hook은 Windows용 Unity 6 프로젝트를 대상으로 한다.

### 기존 Git Hook

설치기가 기존 pre-commit 또는 별도 `core.hooksPath`를 발견하면 해당 설정을 보존하고 경고를 표시한다. 기존 Hook의 성공 경로에 `sh WorkFlowTH/Hooks/check-input || exit 1`을 연결한다. Unity가 하위 폴더에 있으면 저장소 루트에서 `(cd "게임 폴더" && sh WorkFlowTH/Hooks/check-input) || exit 1`을 사용한다. 로컬 Hook은 각 복제본에서 실행되며 GitHub 서버의 병합 조건은 별도다.

## 업데이트

1. WorkFlowTH를 복제한 폴더에서 `git pull --ff-only`를 실행한다.
2. 설치기를 다시 실행한다. 대상에 없는 파일만 추가하고 내용이 같으면 건너뛴다.
3. 기존 공유 파일의 내용이 다르면 설치기가 복사 전에 멈추고 해당 경로를 표시한다. 게임 저장소에서 기존 파일과 새 배포본을 비교해 변경을 반영한 뒤 다시 실행한다. 팀 공통 지침을 계속 배포하려면 WorkFlowTH 원본의 `ProjectFiles/`에도 반영한다.

개인 폴더의 제외 규칙은 Unity 프로젝트 루트에서 `git check-ignore -v -- WorkFlowTH/Local/LocalAgent.md`로 확인한다. Git이 개인 파일을 이미 추적 중이면 설치 전에 해당 파일을 검토한다.

## 린터 수정과 배포

유지보수자는 [분석기 소스](Linter/GameJamAnalyzer.cs)를 수정한 뒤 배포 저장소 루트에서 `dotnet build Linter/WorkFlowTH.Lint.csproj -c Release`를 실행한다. 빌드한 `Linter/bin/Release/netstandard2.0/WorkFlowTH.Lint.dll`을 `ProjectFiles/Assets/`에 복사한다. 함께 배포하는 `.meta`의 `RoslynAnalyzer` 라벨과 GUID를 유지한다.

Git Hook 검사기를 수정하면 `dotnet build InputHook/CheckInput.csproj -c Release`로 빌드한 `CheckInput.dll`을 `ProjectFiles/WorkFlowTH/Hooks/`에 복사한다. 설치된 게임의 `WorkFlowTH/Specs/`와 그 색인은 각 게임 팀이 관리한다.
