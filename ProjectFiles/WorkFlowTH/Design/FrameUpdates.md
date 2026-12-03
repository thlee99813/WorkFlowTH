# 프레임 갱신

- 매 프레임 필요한 처리는 담당 컴포넌트의 `Update`에서 시작한다. 반복 참조는 초기화 때 저장하고 프레임마다 검색·LINQ·문자열 생성·할당을 반복하지 않는다.
- 상태 변경에만 반응하면 이벤트를 쓴다. [프로파일링](Performance.md)에서 개별 호출 비용이 병목이면 공통 틱으로 바꿔 같은 구간을 비교한다.

## 일시정지가 겹칠 때

- 메뉴와 히트스톱이 겹치면 정지 요청을 한 곳에서 관리한다. 각 기능은 자신의 요청만 해제한다. 같은 사유도 요청별로 구분한다.
- 마지막 요청이 풀리면 첫 정지 직전의 배속으로 복구한다. 정지 중에도 움직일 메뉴는 비배율 시간을 쓴다.

## 코루틴을 실행하는 대상의 수명

- 컴포넌트의 `enabled`만 꺼도 코루틴은 계속된다. 화면을 닫을 때 끝낼 작업은 직접 중지한다.
- `SetActive(false)`로 중단된 작업은 다시 열 때 필요한 것만 한 번 시작한다. [코루틴 수명 예제](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/a2b23cd633/skills/unity/unity-csharp-scripting/references/lifecycle-and-coroutines.md)
