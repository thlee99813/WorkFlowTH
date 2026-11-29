# 린트 규칙 색인

`Setup.bat`으로 설치하면 Unity가 스크립트를 컴파일할 때 Roslyn 분석기를 실행한다. Console에 표시된 경고 번호로 원인과 수정 방향을 찾는다. 경고는 기존 코드에도 표시될 수 있다.

| 번호 | 검사 대상 | 경고 예시 → 통과 예시 | 지침 |
| --- | --- | --- | --- |
| `WTH001` | 상수를 제외한 private 필드 선언 | `private float moveSpeed;` → `private float _moveSpeed;` | [C# 표기](../Design/CSharpStyle.md) |
| `WTH002` | 필드와 지역의 `const` 선언 | `const int MaxItemCount = 10;` → `const int MAX_ITEM_COUNT = 10;` | [상수 표기](../Design/CSharpStyle.md) |
| `WTH003` | Unity의 `UnityEngine.Input` 메서드 호출·프로퍼티 접근 | `Input.GetKeyDown(KeyCode.A)` → 프로젝트의 이동 액션에서 입력 읽기 | [입력](../Design/Input.md) |
| `WTH004` | MonoBehaviour의 `Update`, `FixedUpdate`, `LateUpdate` 본문에서 직접 호출하는 씬 전체 검색 | `GameObject.Find("Player")` → Inspector에 연결하거나 초기화 시 참조 저장 | [프레임 갱신](../Design/FrameUpdates.md) |

컴파일에 포함된 `Assets/` 스크립트에서 검사하며 생성 코드와 `Assets/Plugins/`, `Assets/ThirdParty/`는 제외한다. 컴파일 범위에 들어온 다른 에셋 코드도 위치에 따라 경고가 날 수 있다. 필드 이름은 자동 수정하지 않는다.

`WTH003`은 [Git 입력 Hook](../Design/Input.md)에서도 검사한다. Hook은 커밋에 추가된 구 입력 사용을 보고하면 실패한다.

지역 변수·매개변수의 camelCase, 단순 상태와 복합 판단의 구분, 이벤트 해제 시점과 필드 초기화 위치는 코드 리뷰에서 확인한다. [UI와 이벤트](../Design/UIAndEvents.md) · [데이터와 상태](../Design/DataAndState.md) · [외부 API](../Design/ExternalAPIs.md)
