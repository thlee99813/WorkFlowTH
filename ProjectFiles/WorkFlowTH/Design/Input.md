# 입력

새 입력 기능은 Unity Input System으로 구현한다. 기존 `InputAction`, 입력 액션 에셋 또는 `PlayerInput` 컴포넌트와 활성 액션 맵을 확인한다. 입력을 받으면 이동, 전투, 상호작용을 담당하는 컴포넌트에 플레이어의 의도를 전달한다.

입력에 반응이 없으면 해당 입력 액션이 발생하는지 먼저 확인한다. 카메라 입력이 정상적으로 전달되면 [카메라](Camera.md)에서 다음 확인 항목을 찾는다.

Unity 컴파일 중 구 입력 API를 사용하면 `WTH003` 경고를 표시한다.

## 키 재지정

기존 Input Action에서 바꿀 장치와 바인딩을 찾는다. 변경 중 취소하거나 같은 액션 맵에서 이미 쓰는 키를 선택했을 때의 동작을 정한다. 완료하거나 취소하면 재지정 작업이 건 입력 차단만 해제한다. 어느 액션 맵을 활성화할지는 현재 열린 화면을 기준으로 정한다. 설정을 저장하는 게임은 바인딩 오버라이드를 불러온 뒤 변경한 키로 실제 조작해 본다. [Unity 키 재지정 원문](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/c6ca6c41c839b68319ffc08430b99ab768debc32/skills/unity/unity-input-system/references/rebinding.md)

## Rigidbody에 입력을 적용할 때

기본 고정 물리 갱신을 쓰는 캐릭터라면 입력 액션에서 받은 이동 방향을 저장하고 `FixedUpdate`에서 Rigidbody에 적용한다. 액션이 취소되면 저장한 방향도 초기화한다. 점프처럼 한 번만 실행할 입력은 눌림을 기억했다가 물리 갱신 때 한 번 소비한다. 짧게 눌렀다 떼어도 점프가 한 번 발생하는지 확인한다. [Unity 2D 물리 입력 예제](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/9390ae0fb7/skills/unity/unity-physics/references/physics-2d.md)

## 여러 화면이 같은 입력을 받을 때

같은 액션에 여러 화면이 반응하면 현재 입력을 받을 대상을 정한다. 예를 들어 설정 창 위에 확인 팝업이 있으면 취소 입력 한 번으로 팝업만 닫는다. 같은 입력이 아래 설정 창이나 게임플레이까지 전달되지 않게 한다. 반대로 게임을 계속 조작해야 하는 HUD는 해당 조작을 통과시킨다. 키 이름이나 특정 팝업 스택 구현은 기존 입력 구조에 맞춘다.
