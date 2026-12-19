<h1 align="center">WorkFlowTH</h1>

<p align="center">Unity 게임잼을 위한 AI 에이전트 워크플로우</p>

<p align="center">
  <img alt="Windows" src="https://img.shields.io/badge/Windows-0078D4?style=flat-square">
  <img alt="Unity 6000.3.23f1" src="https://img.shields.io/badge/Unity-6000.3.23f1-222222?style=flat-square&amp;logo=unity">
  <img alt="Codex" src="https://img.shields.io/badge/Codex-000000?style=flat-square">
  <img alt="Claude Code" src="https://img.shields.io/badge/Claude_Code-D97757?style=flat-square&amp;logo=claude&amp;logoColor=white">
</p>

<br>

<p align="center">
  <a href="https://github.com/thlee99813/WorkFlowTH/releases/latest/download/Setup_WFTH.bat">
    <img src="https://img.shields.io/badge/%E2%AC%87_DOWNLOAD-Setup__WFTH.bat-238636?style=for-the-badge&amp;logo=github&amp;logoColor=white" height="45" alt="Setup_WFTH.bat 다운로드">
  </a>
</p>

<p align="center">
  <a href="https://github.com/thlee99813/WorkFlowTH/releases/latest">릴리스 노트</a>
  &nbsp; · &nbsp;
  <a href="ProjectFiles/AGENTS.md">팀 작업 지침</a>
  &nbsp; · &nbsp;
  <a href="ProjectFiles/WorkFlowTH/Map.md">전체 색인</a>
</p>

---

Windows에서 사용 가능한 Unity 게임잼용 작업 지침과 도구 모음이다.

Unity 프로젝트 폴더에서 `Setup_WFTH.bat`을 실행하고, 같은 폴더에서 에이전트와 작업을 진행한다.

## 시작하기

1. **Setup_WFTH.bat 다운로드**를 누른다.
2. 아래 표에 맞춰 대상 폴더에 파일을 넣고 더블클릭하거나, 폴더를 `Setup_WFTH.bat` 위로 끌어 놓는다.
3. **설치 경로**를 확인하고 `Y`에 화살표를 두고 `Enter` 를 눌러 설치한다. `N`을 선택할 경우 경로를 지정할 수 있다.
4. 반영 완료 후 에이전트에서 **작업 폴더**(`AGENTS.md`가 있는 위치)를 열고 새 대화를 시작한다.

| 현재 상태 | 설치할 폴더 | 설치 결과 |
| --- | --- | --- |
| 게임을 구상하는 중 | 빈 작업 폴더 | 공통 지침과 기획 문서, TODO·아트 스킬을 준비한다. Unity와 Git은 필요 없다. |
| 기존 Unity 게임이 있음 | `Assets`, `Packages`, `ProjectSettings`가 있는 프로젝트 루트 | 공통 파일과 함께 `Assets/`에 린터 DLL과 `.meta`를 설치한다. |
| 작업 폴더 바로 아래에 Unity 프로젝트가 하나 있음 | 상위 작업 폴더 | 지침은 상위에 두고 린터는 하위 프로젝트에 설치한다. |

릴리스 버전은 `Setup_WFTH.bat`의 버전이다. 단독으로 실행하면 경로 확인 후 이 저장소의 **최신 `main`** ZIP을 내려받아 `%LOCALAPPDATA%\WorkFlowTH\Releases`에 보관하고 설치기를 실행한다. 전체 복제본의 `Setup_WFTH.bat`은 로컬 배포본을 사용한다. 이때 더블클릭하면 설치할 폴더 경로를 먼저 묻는다.

### 최초 실행 시 확인 사항

- **Windows 보안 경고**는 인터넷에서 받은 배치 파일을 실행하기 전에 표시될 수 있다. 다운로드 출처와 파일명을 확인한 뒤 실행한다. 설치 프로그램은 Windows 보안 설정을 변경하지 않는다.
- **환경 파일 보호**는 설치기가 `.codex/hooks.json`에 등록한다. 프로젝트를 신뢰한 후 데스크톱의 **설정 → Hooks** 또는 CLI의 `/hooks`에서 새 Hook을 검토하고 신뢰한다. Hook 정의가 바뀌면 다시 검토해야 한다. 승인 전에는 해당 Hook이 실행되지 않는다.

## 나중에 Unity를 만들 때

`TestProject`에 먼저 설치하고 Unity Hub에서 그 아래에 `Game` 프로젝트를 만든다. 
에이전트에서는 계속 `TestProject`를 연다.

```text
TestProject/
├── AGENTS.md
├── CLAUDE.md
├── .agents/
├── .codex/
├── WorkFlowTH/
└── Game/
    ├── Assets/
    ├── Packages/
    └── ProjectSettings/
        └── ProjectVersion.txt
```

- 첫 Unity 작업을 요청하면 에이전트가 [연결 스크립트](ProjectFiles/WorkFlowTH/ConnectUnity.ps1)로 미리 받아 둔 린터를 설치한다. 폴더를 열기만 해서는 실행되지 않는다.
- 하위 프로젝트가 여러 개면 작업할 폴더 이름을 알려 준다. 예를 들어 “Game 프로젝트의 시작 씬에 타이틀 UI를 만들어 줘”라고 요청한다.
- 직접 연결하려면 작업 폴더에서 아래 명령을 실행한다. 프로젝트가 작업 폴더 자체라면 `-Project "Game"`을 생략한다.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\WorkFlowTH\ConnectUnity.ps1 -Project "Game"
```

## 팀 공유와 업데이트

각 팀원은 자기 PC에서 한 번씩 설치한다. Git을 쓴다면 작업 폴더 전체를 저장소에 포함한다. Setup은 Git 저장소를 생성하거나 원격에 올리지 않는다.

| 구분 | 경로 |
| --- | --- |
| 팀에서 커밋할 파일 | `AGENTS.md`, `CLAUDE.md`, `.agents/`, `.codex/`, `WorkFlowTH/`의 공유 파일, Unity의 `Assets/WorkFlowTH.Lint.dll`과 `.meta` |
| 게임별 합의와 진행 상황 | [팀 규칙](ProjectFiles/WorkFlowTH/Project/ProjectAgent.md), [팀 TODO](ProjectFiles/WorkFlowTH/Project/TODO.md), [시스템 Spec](ProjectFiles/WorkFlowTH/Specs/Map.md) |
| 개인 지침과 작업물 | `WorkFlowTH/Local/LocalAgent.md`, `WorkFlowTH/Local/References/`, `WorkFlowTH/Local/Temp/`. 나중에 Git을 초기화해도 `WorkFlowTH/Local/`은 제외된다. |

업데이트하려면 원래 작업 폴더에 단독 Setup을 다시 실행한다. 복제본을 쓰면 먼저 배포 저장소에서 `git pull --ff-only`를 실행한다.

- 최초 배포본(`1a74ce3`)부터 알려진 원본만 교체한다. 팀에서 수정한 공유 파일은 건너뛰고 경로를 표시한다. 나머지 파일은 갱신한다.
- 게임별 팀 규칙, TODO, Spec 색인과 개인 파일은 보존한다. 기존 `.codex/hooks.json`에는 환경 파일 보호 Hook을 한 번만 추가한다.
- 팀 규칙을 `AGENTS.md`에 직접 적었다면 `WorkFlowTH/Project/ProjectAgent.md`로 옮긴다. `AGENTS.md`를 수정한 채로 두면 이후 업데이트에서 건너뛴다. 다시 업데이트를 받으려면 해당 버전의 배포 원본으로 되돌리고 설치한다.

## TODO List 제작

1. 작업 폴더에서 만드려고 하는 게임에 대해 자유롭게 설명한다. [팀 TODO 스킬](ProjectFiles/.agents/skills/team-todo/SKILL.md)이 한 번에 2~3개씩 핵심 질문을 좁힌다.
2. 구현범위와 담당자를 정하면 기획 문서와 [팀 TODO](ProjectFiles/WorkFlowTH/Project/TODO.md)에 기능별 세부 작업, 시작 전 질문, 완료 조건을 기록한다. 게임 저장소에 팀과 공유한다.
3. “○○ 작업 시작하자”라고 하면 그에 맞는 **TODO** 를 불러온다. 남은 세부 질문에 답한 뒤 해당 작업을 구현하고 검증한다. “뭐 남았지?”로 진행 상황을 확인한다.

## 작업 흐름

- 구현을 요청하면 에이전트가 파일을 직접 수정한다. 변경안을 먼저 보려면 “수정안만 보여줘”라고 요청한다.
- [작업별 바로가기](ProjectFiles/AGENTS.md#작업-전)에서 해당 폴더의 색인을 연다. 작업 분류가 어려우면 [전체 색인](ProjectFiles/WorkFlowTH/Map.md)을 본다.
- 시스템 동작이 바뀌면 게임의 Spec을 갱신한다. 시안은 `WorkFlowTH/Temp/`, 개인 작업물은 `WorkFlowTH/Local/Temp/`에 둔다.
- Unity가 컴파일할 때 [린터 규칙](ProjectFiles/WorkFlowTH/Lint/Rules.md)에 따라 경고를 표시한다. Git 훅은 Unity를 실행하지 않는다.

## 캐릭터 일러스트와 도트화

- [캐릭터 스킬](ProjectFiles/.agents/skills/character-illustration/SKILL.md)은 화풍과 개별 디자인을 구분한다. 개인 레퍼런스는 게임의 `WorkFlowTH/Local/References/Style/`과 `Characters/`에 둔다. Setup은 이 두 폴더를 만들고 기존 이미지를 보존한다.
- 상반신 일러스트 한 장에 “이 캐릭터를 도트화해 줘”라고 요청하면 [픽셀 아트 스킬](ProjectFiles/.agents/skills/pixel-art/SKILL.md)이 [전신 원화 준비부터 게임용 도트 완성까지](ProjectFiles/WorkFlowTH/Art/CharacterSprite.md) 이어서 진행한다. 불규칙한 격자만 Pixel Snapper로 교정한다. Aseprite에서 마무리해 투명 PNG 한 장과 편집 파일을 만든다.
- `Setup_WFTH.bat`은 Windows x64용 [Pixel Snapper 1.0.0](https://github.com/Hugo-Dz/spritefusion-pixel-snapper/tree/eae587e790dd958d1a8ff35a4ea4a7641d74fcfc)을 게임의 `WorkFlowTH/Local/Tools/PixelSnapper/1.0.0/`에 설치한다. 실행 파일과 중간 PNG는 게임 Git에서 제외된다. [MIT 고지](Tools/PixelSnapper/LICENSE)와 [의존성 고지](Tools/PixelSnapper/THIRD-PARTY.txt)를 함께 배포한다.
- Unity를 만들기 전에도 도트를 제작할 수 있다. `Tools/Aseprite/`에는 Aseprite 배치 모드를 호출하는 로컬 MCP 서버가 있다. `inspect_sprite`와 `pixelize`만 제공한다. 실행 중인 에디터의 미저장 내용은 사용하지 않는다.

### Aseprite MCP 자동 등록

1. `Setup_WFTH.bat`은 작업 폴더 설정 후 일반 설치판과 Steam 라이브러리에서 Aseprite를 찾는다. 설치 경로가 다르면 `ASEPRITE_PATH`에 실행 파일의 전체 경로를 지정한다.
2. Aseprite 1.3과 Node.js 22 이상을 준비한다. Codex에 포함된 Node.js도 사용할 수 있다. Setup은 설치된 Codex CLI와 Claude Code CLI 각각의 사용자 설정에 `aseprite`를 등록한다. 이 설정은 해당 PC의 다른 프로젝트에서도 사용한다. 경로는 게임 저장소에 기록하지 않는다.
3. 새로 등록한 앱을 다시 연다. `codex mcp get aseprite` 또는 `claude mcp get aseprite`로 확인한다. 서버가 참조하는 배포 캐시 또는 복제본 폴더는 유지한다.

기존에 같은 이름의 서버가 있으면 설정과 활성 상태를 유지한다. 복제본을 이동했다면 기존 등록 경로를 확인하고 해당 도구에서 갱신한다. 필요한 프로그램이 없거나 등록에 실패해도 기본 설치는 끝난다. 필요한 도구를 준비한 후 Setup을 다시 실행한다. 자동 등록을 생략하려면 실행 전에 환경 변수 `WORKFLOWTH_SKIP_MCP`를 `1`로 지정한다.

## 팀 Git 작업

- 일반 작업은 `main`에서 진행한다. 실험이나 여러 기능에 영향을 주는 구조 변경은 짧게 쓸 작업 브랜치로 분리한다.
- Fetch → Commit → Pull(Merge) → 검증 → 원격 `main` Push까지 포함한다. 임시 브랜치는 최신 `main`에 병합한다. Rebase와 강제 Push는 금지한다.
- 팀 TODO의 작업은 [세부 작업 하나를 커밋 하나로](ProjectFiles/.agents/skills/team-commit/SKILL.md#todo-단위-커밋) 올린다.
- 충돌하면 양쪽의 동작과 영향을 설명하고 사용자가 선택한 결과를 반영한다.

## 환경 파일 보호

Codex가 패치를 적용하기 전에 추가·수정·삭제·이동 경로를 검사한다. `.env`, `.env.local` 등은 차단하고 정확히 `.env.example`인 샘플 파일은 허용한다. 셸 명령에 보호 대상 경로가 직접 나타나면 존재와 속성을 확인하는 단독 `Test-Path`, `Get-Item`만 허용한다. `cat`, `type`, `Get-Content` 등으로 내용을 읽는 요청은 차단한다. Hook 자체는 파일 내용과 명령을 기록하지 않는다.

이 Hook은 신뢰한 프로젝트의 편집·셸 도구에 적용된다. 동적으로 조합한 셸 경로, 별도 프로그램·외부 편집기와 모든 MCP 쓰기까지 통제하려면 운영체제나 샌드박스의 파일 권한을 사용한다.

## 린터 배포

유지보수자는 `dotnet build Linter/WorkFlowTH.Lint.csproj -c Release` 후 `Linter/bin/Release/netstandard2.0/WorkFlowTH.Lint.dll`을 `ProjectFiles/Assets/`에 복사한다. 배포 DLL의 `.meta`와 GUID는 유지한다.

## 지침 수정

1. 실제 요청과 잘못된 첫 행동 또는 결과를 한 줄로 적는다.
2. 같은 실수를 막을 조건과 행동을 짧게 쓴다. 게임에만 해당하는 규칙은 그 게임의 `ProjectAgent.md`에 둔다.
3. 같은 모델과 프로젝트 상태에서 새 대화 두 개에 같은 요청을 준다. 기존 지침과 변경 지침의 첫 행동, 수정 범위, 플레이 결과, 검증 누락을 비교한다.
4. 문제가 개선되고 관련 없는 작업이 늘지 않으면 반영한다. 공유 파일을 바꾸거나 통합할 때는 이전 원본의 해시를 `PreviousRelease.json`에 보존하고 기존 설치본의 업데이트와 재설치를 확인한다.
