# 프레임 저하 진단

끊김이 발생하는 씬과 조작을 정해 같은 구간을 반복한다. 가능하면 대상 기기에서 Unity Profiler로 CPU·GPU 프레임 시간을 확인하고, 느린 프레임에 스크립트 할당이나 GC가 겹쳤는지 본다.

스크립트 할당이 반복되면 해당 호출부부터 비교한다. GPU 시간이 길면 렌더 해상도나 겹치는 투명 이펙트 중 하나를 바꿔 같은 장면에서 측정한다. 가장 큰 원인 하나를 수정한 뒤 같은 기기·씬·설정에서 전후 프레임 시간을 기록한다. 수직 동기화나 프레임 제한이 걸려 FPS가 같아도 CPU·GPU 시간은 달라질 수 있다. [성능 진단 원문](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/796d4e3/skills/disciplines/performance-optimization/SKILL.md)
