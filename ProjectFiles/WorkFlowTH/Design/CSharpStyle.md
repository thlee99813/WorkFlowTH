# C# 표기와 상태 조회

| 대상 | 표기 | 예시 |
| --- | --- | --- |
| 타입, 메서드, 프로퍼티 | PascalCase | `PlayerMovement`, `TakeDamage()`, `CurrentHealth` |
| private 필드 | 밑줄 한 개 뒤에 camelCase | `_moveSpeed`, `_itemCount` |
| 지역 변수와 매개변수 | camelCase | `moveSpeed`, `itemCount` |
| 필드·지역 상수 | UPPER_SNAKE_CASE | `MAX_ITEM_COUNT` |

상수는 접근 제한자에 관계없이 상수 표기를 쓴다. `private const int MAX_ITEM_COUNT = 10;`처럼 작성한다. 약어는 강제하지 않는다. `itemCount`를 `itemCnt`로 바꿀 필요는 없다. 일반 스크립트 파일은 주요 타입 이름에 맞추고, 역할별 partial 파일은 `타입명_역할.cs`로 구분할 수 있다.

저장한 상태를 읽거나 간단히 판정할 때는 프로퍼티를 쓴다. 여러 조건을 검사해 행동 여부를 결정할 때는 메서드를 쓴다. 조회 중에는 상태 변경과 자원 소비를 피한다.

```csharp
public bool IsDead => _currentHealth <= 0f;
public bool CanRun() => !IsDead && _target != null && _remainingCooldown <= 0f;
```

필드는 실제 시작값을 알 수 있는 곳에서 초기화한다. 프리팹에 지정할 값은 Inspector에서 설정한다. 설정 에셋의 최대 체력을 읽어야 한다면 `Awake()`나 기존 초기화 메서드에서 대입한다. 형식을 맞추기 위한 `= 0f`는 요구하지 않는다.

상태 변경에 검증이나 이벤트가 필요하면 담당 메서드로 모은다. 모든 클래스에 공통 베이스나 전용 특성을 붙일 필요는 없다. 직렬화된 필드의 이름을 바꿀 때는 씬·프리팹의 기존 값과 참조도 보존한다. 자동 경고 범위는 [린트 색인](../Lint/Map.md)에서 확인한다.
