# 충돌·타일·길찾기

## 충돌 이벤트가 발생하지 않을 때

문제가 난 두 인스턴스의 Collider와 Rigidbody가 같은 2D 또는 3D 물리 체계를 쓰는지 본다. 두 레이어의 충돌 설정, 트리거 설정, 코드의 콜백 종류를 대조한다. 얇은 벽을 빠른 물체만 통과한다면 해당 물체의 연속 충돌 검사 설정을 확인한다. [Unity 물리 원문](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/9390ae0fb7/skills/unity/unity-physics/SKILL.md)

## 타일 경계에서 캐릭터가 걸릴 때

같은 Grid에서 바닥, 충돌 지형, 앞쪽 장식을 필요한 Tilemap으로 나눈다. 캐릭터를 막아야 하는 타일에 충돌을 둔다. 평평한 바닥의 타일 경계에서 걸리면 지형의 `TilemapCollider2D`와 `CompositeCollider2D`가 하나의 충돌 윤곽을 만드는지 확인한다. 자동 연결 타일이 필요하면 기존 팔레트와 2D Tilemap Extras 설치 여부를 먼저 본다. [Unity 타일맵 원문](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/9390ae0fb7/skills/unity/unity-tilemap-2d/SKILL.md)

## 캐릭터가 목적지 앞에서 멈출 때

NavMesh를 쓰는 씬에서는 Surface와 캐릭터의 Agent Type을 대조하고, 시작점과 목적지가 이동 가능한 영역에 있는지 확인한다. 경로 계산이 끝나면 경로 상태를 확인한다. 완전한 경로일 때 남은 거리와 정지 거리로 도착을 판정한다. NavMeshAgent와 물리 코드가 같은 캐릭터의 위치를 동시에 갱신하면 위치를 담당할 컴포넌트를 하나로 정한다. [Unity NavMesh 원문](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/d7af7c9/skills/unity/unity-navmesh/SKILL.md)
