# 조작 비교와 레벨 초안

## 조작 방식을 결정할 때

먼저 팀이 플레이로 답할 질문 하나를 정한다. 예를 들어 “퍼즐 조각을 클릭해서 돌릴 때와 드래그를 놓아서 돌릴 때, 어느 쪽에서 의도한 방향을 더 쉽게 맞추는가?”처럼 쓴다.

같은 씬에서 같은 카메라와 퍼즐 조각을 사용한다. Inspector에서 조작 방식만 전환할 수 있게 하면 팀원이 같은 배치로 두 방식을 비교할 수 있다. 선택한 동작과 이유를 기존 기획 문서에 한 줄로 남기고, 실제 씬에 적용할 때 관련 Spec을 갱신한다. [프로토타입 원문](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/cbd05ea5d47f101c79f59ab010b055557250c4d2/skills/workflows/prototype-fast/SKILL.md)

## 레벨 초안을 만들 때

프로젝트의 플레이어 프리팹을 배치한다. 실제 충돌체 크기와 이동 거리를 기준으로 기본 도형을 놓아 입구, 갈림길, 목적지를 만든다. 가장 좁은 통로와 반드시 건너야 하는 구간을 직접 조작해 통과해 본다.

열쇠나 능력이 필요한 문이 있으면 시작점부터 획득과 통과 순서를 따라간다. 예를 들어 열쇠가 잠긴 문 뒤에 놓여 있으면 방들이 연결돼 있어도 진행이 막힌다. 이동과 진행 순서를 확인한 뒤 그 치수에 맞춰 아트를 입힌다. [레벨 설계 원문](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/5dea243/skills/disciplines/level-design/SKILL.md)
