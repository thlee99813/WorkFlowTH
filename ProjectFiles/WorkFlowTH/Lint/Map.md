# 린터 경고 색인

| 경고 | 확인할 내용 |
| --- | --- |
| `WTH001` | 상수가 아닌 private 필드는 `_moveSpeed`처럼 밑줄 하나로 시작하는 camelCase로 쓴다. |
| `WTH002` | 필드·지역 상수는 `MAX_ITEM_COUNT`처럼 UPPER_SNAKE_CASE로 쓴다. |
| `WTH003` | 구 `UnityEngine.Input`을 호출하면 프로젝트의 [New Input System 액션](../Design/Input.md)으로 바꾼다. |
| `WTH004` | `Update`, `FixedUpdate`, `LateUpdate`에서 씬 전체 검색을 직접 호출하면 [참조를 연결하거나 초기화 시 저장](../Design/FrameUpdates.md)한다. |

Unity 컴파일 시 팀의 `Assets/` 스크립트를 검사한다. 생성 코드와 `Assets/Plugins/`, `Assets/ThirdParty/`는 제외한다. 이름 표기는 [C# 지침](../Design/CSharpStyle.md)을 따른다.

## 컴파일 확인

수정 전에는 기존 진단을 확인한다. 로그가 없으면 기존과 신규를 구분할 근거가 있는지 확인한다.

- 에디터가 닫혀 있으면 프로젝트 버전의 `Unity.exe -batchmode -quit -projectPath "<프로젝트>" -logFile "<새 로그>"`를 실행한다. 종료 코드가 0인지 확인한다.
- 에디터가 열려 있으면 해당 에디터에서 변경을 반영한다. Windows 기본 로그는 `%LOCALAPPDATA%\Unity\Editor\Editor.log`다. 별도 로그를 지정했다면 그 경로를 쓴다.

1. 대상 프로젝트에서 변경한 어셈블리의 컴파일이 끝났는지 확인한다.
2. 이번 컴파일 구간에서 `error CS`, `warning WTH`와 분석기 로드·실행 오류를 찾는다. 같은 진단의 중복 출력은 한 건으로 센다. 기존 경고는 파일·규칙·대상으로 비교한다.
3. 실패하면 원인을 보고한다. 컴파일 실행, 린터 동작 또는 경고의 발생 시점을 확인할 수 없으면 해당 항목을 미검증으로 적는다. 검색 결과가 비었다는 이유만으로 통과 처리하지 않는다.
