---
name: unity-rename-field
description: Unity가 직렬화하는 C# 필드의 이름을 변경할 때 씬·프리팹·데이터 에셋에 저장된 기존 값과 참조를 보존한다.
---

# 직렬화 필드 이름 변경

1. 원래 필드가 Unity 직렬화 대상인지 확인한다. 이름만 바꾸고 타입과 소유 컴포넌트가 같으면 새 선언에 `[FormerlySerializedAs("이전이름")]`을 붙인다. 네임스페이스는 `UnityEngine.Serialization`이다. 이미 기록된 이전 이름도 보존한다.
2. 예를 들어 `[SerializeField] private float moveSpeed;`는 `[FormerlySerializedAs("moveSpeed"), SerializeField] private float _moveSpeed;`로 바꾼다. C# 호출부와 커스텀 Inspector의 `FindProperty("moveSpeed")` 같은 문자열 참조도 새 이름으로 맞춘다.
3. 타입이나 소유 컴포넌트까지 달라지면 기존 값을 어떻게 변환할지 정하고 이전 필드를 지우기 전에 옮긴다. 변경 전 기본값과 다른 값이 저장된 프리팹이나 인스턴스를 골라, 변경 후 같은 값과 오브젝트 참조가 유지되는지 확인한다.
