# 제출 빌드

프로젝트의 기존 빌드 메서드나 Build Profile에서 대상 플랫폼, 출력 경로, 포함할 씬과 첫 씬을 확인한다. 배치 모드에서는 `-buildTarget`을 제출 플랫폼에 맞춘다.

에디터 스크립트에서 `BuildPipeline.BuildPlayer`를 호출하면 반환된 `BuildReport.summary.result`를 확인한다. `BuildResult.Succeeded`일 때만 성공을 보고하고 생성한 파일 경로를 적는다. 실패하거나 취소되면 빌드 로그 경로와 결과를 남기고 배치 실행도 실패로 종료한다. 같은 출력 폴더에는 이전 빌드가 남아 있을 수 있다.

제출본 실행까지 요청받으면 생성한 플레이어에서 첫 씬을 열어 확인한다. 빌드 결과와 실행 결과를 구분해 보고한다. [Unity 빌드 스크립트 예제](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/704e9f6595/skills/unity/unity-build-pipeline/references/ci-build-script.md)
