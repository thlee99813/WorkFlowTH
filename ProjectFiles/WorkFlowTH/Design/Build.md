# 제출 빌드

- 기존 빌드 메서드나 Build Profile에서 플랫폼·출력 경로·포함 씬·첫 씬을 확인한다. 배치 모드는 `-buildTarget`을 제출 플랫폼에 맞춘다.
- `BuildPipeline.BuildPlayer`는 `BuildReport.summary.result`가 `BuildResult.Succeeded`일 때만 성공으로 보고하고 출력 경로를 적는다. 실패·취소 시 로그 경로를 남기고 배치 실행도 실패로 종료한다.
- 실행 확인을 요청받으면 방금 만든 플레이어에서 첫 씬을 연다. 빌드 결과와 실행 결과를 구분한다.
