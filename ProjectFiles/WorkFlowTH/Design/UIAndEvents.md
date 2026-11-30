# UI와 이벤트

View는 텍스트·이미지·패널을 표시하고 사용자의 선택을 알린다. 결과 계산, 보상 지급, 씬 전환은 해당 기능의 담당자가 수행한다. 예를 들어 결과 창은 `Closed`를 발행하고, 진행 컨트롤러가 그 뒤에 할 일을 결정한다.

| 상황 | 연결 방식 |
| --- | --- |
| 씬이나 프리팹에서 대상이 정해진 버튼 | Inspector의 `Button.onClick`에 연결한다. |
| 실행 중 만드는 버튼이나 항목별 데이터가 다른 버튼 | 코드에서 `AddListener`로 연결하고 같은 리스너를 해제한다. |
| 컴포넌트 사이에 상태 변경을 알릴 때 | 표준 C# `event Action` 또는 `event Action<T>`을 사용할 수 있다. |

구독과 해제 시점은 구독자의 수명에 맞춘다. 체력처럼 현재 값이 있는 상태는 화면을 열 때 변경 이벤트를 구독하고, 즉시 현재 값으로 한 번 그린다. 예를 들어 HUD가 닫힌 동안 체력이 100에서 60으로 바뀌었다면 다시 연 첫 화면에 60이 표시돼야 한다.

```csharp
private void OnEnable()
{
    _health.Changed += RefreshHealth;
    RefreshHealth(_health.CurrentHealth);
}

private void OnDisable() => _health.Changed -= RefreshHealth;
```

Inspector와 코드가 같은 동작을 중복 연결하지 않는지 확인한다. 닫았다 다시 연 화면에서 버튼을 한 번 눌러 콜백도 한 번만 실행되는지 본다.
