# 린터 경고와 검사 범위

| 경고 | 확인할 내용 |
| --- | --- |
| `WTH001` | 상수가 아닌 private 필드는 `_moveSpeed`처럼 밑줄 하나로 시작하는 camelCase로 쓴다. |
| `WTH002` | 필드·지역 상수는 `MAX_ITEM_COUNT`처럼 UPPER_SNAKE_CASE로 쓴다. |
| `WTH003` | 구 `UnityEngine.Input`을 호출하면 프로젝트의 [New Input System 액션](../Design/Input.md)으로 바꾼다. |
| `WTH004` | `Update`, `FixedUpdate`, `LateUpdate`에서 씬 전체 검색을 직접 호출하면 [참조를 연결하거나 초기화 시 저장](../Design/FrameUpdates.md)한다. |

Unity 컴파일 시 팀의 `Assets/` 스크립트를 검사한다. 생성 코드와 `Assets/Plugins/`, `Assets/ThirdParty/`는 제외한다. 이름 표기는 [C# 지침](../Design/CSharpStyle.md)을 따른다.
