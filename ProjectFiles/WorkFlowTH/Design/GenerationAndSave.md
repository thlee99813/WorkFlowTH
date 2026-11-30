# 랜덤 생성과 저장

## 같은 배치를 다시 열 때

배치 코드에 전용 난수 생성기를 전달한다. 장식 이펙트가 난수를 소비해도 방이나 아이템의 배치 결과는 유지돼야 한다. 타일, 배치 위치, 출구를 데이터로 먼저 만든 뒤 그 결과를 씬에 배치한다.

문제가 발생하면 시드, 생성 설정, 빌드 또는 생성 규칙 버전을 함께 기록한다. 같은 조건으로 다시 열어 문제가 난 위치가 일치하는지 본다. 시작점에서 출구까지 이동할 수 있어야 하는 게임이라면 그 경로도 확인한다. [절차 생성 원문](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/c11e51a/skills/disciplines/procedural-gen/SKILL.md)

## 재실행 후 진행을 복구할 때

저장 데이터에는 재개에 필요한 ID, 값, 저장 형식 버전을 적는다. 씬 오브젝트 참조는 불러온 ID로 다시 연결한다. 생성 규칙을 바꾼 뒤에도 예전 맵을 그대로 열어야 한다면 복구에 필요한 배치 결과도 저장한다.

파일로 저장할 때는 같은 디렉터리의 임시 파일에 기록을 마친 뒤 기존 저장 파일을 교체한다. 이전 저장이 있는 상태에서 새 기록이 실패해도 이전 진행을 불러올 수 있는지 확인한다. [저장 원문](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/b29cd9c/skills/disciplines/save-systems/SKILL.md)
