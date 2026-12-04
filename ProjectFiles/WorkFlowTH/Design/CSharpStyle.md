# C# 표기와 상태 조회

기존 스크립트를 수정하기 전에 `WorkFlowTH/Specs/`에서 프로젝트 상대 경로로 검색한다. 결과가 없으면 파일명으로 찾아 관련 Spec을 읽는다.

| 대상 | 표기 | 예시 |
| --- | --- | --- |
| 타입, 메서드, 프로퍼티 | PascalCase | `PlayerMovement`, `TakeDamage()`, `CurrentHealth` |
| private 필드 | 밑줄 한 개 뒤에 camelCase | `_moveSpeed`, `_itemCount` |
| 지역 변수와 매개변수 | camelCase | `moveSpeed`, `itemCount` |
| 필드·지역 상수 | UPPER_SNAKE_CASE | `MAX_ITEM_COUNT` |

- `const`는 접근 제한자와 관계없이 상수 표기를 쓴다. [자동 검사 범위](../Lint/Rules.md)
- 단순 상태 조회는 프로퍼티, 여러 조건을 조합하는 행동 판정은 메서드로 둔다. 조회 중 상태 변경과 자원 소비를 금지한다.
- 프리팹 설정은 Inspector에서, 설정 에셋에 의존하는 값은 초기화 시점에 대입한다.
- 직렬화 필드 이름을 바꾸면 `FormerlySerializedAs`와 커스텀 Inspector 연결을 확인하고 기존 값을 보존한다.
- 필수 참조가 빠지면 오브젝트와 필드 이름을 포함한 오류를 남긴다.
- Unity API와 설치된 패키지는 담당 컴포넌트에서 기존 호출 방식을 따른다. 여러 구현을 같은 호출부에서 교체할 때 인터페이스를 쓴다.
