# 모바일 앱 작업 규칙

`apps/mobile`에서 작업할 때 따른다. 저장소 공통 규칙은 루트의 `AGENTS.md`에 있다.

## 먼저 읽을 것

- 코드를 어디에 두는지: [`docs/architecture/mobile.md`](../../docs/architecture/mobile.md)
- 앱과 서버가 나눠 맡는 일: [`docs/architecture/server.md`](../../docs/architecture/server.md)
- 무엇을 만드는지: [`docs/function-spec/`](../../docs/function-spec/README.md)

## 구조

- 새 파일은 레이어 폴더(`app`, `features`, `domain`, `data`, `core`, `designsystem`) 안에 둔다. `lib/` 바로 아래에는 `main.dart`만 둔다.
- 화면(`features`)에서 서버나 기기 SDK를 직접 부르지 않는다. `domain`의 계약을 거친다.
  - 예외는 위젯을 돌려주는 기기 장치(카메라, 영상 재생, 지도 배경)다. 그 기능의 장치 폴더(`recorder/`, `playback/`, `backdrop/`)에 두고, SDK 준비도 거기서 맡는다. 앱을 시작할 때 `app/di`가 준비를 부르고, 화면은 provider로 받은 장치만 쓴다. 자세한 것은 [`docs/architecture/mobile.md`](../../docs/architecture/mobile.md)의 "기기 기능"에 있다.
- 기능끼리 서로 import하지 않는다.
- `domain`에는 Flutter, Riverpod, 서버 SDK를 넣지 않는다.
- `lib/` 안의 import는 `package:monoon/...`으로 쓴다.
- 어디에 둘지 애매하면 추측으로 정하지 않고, 문서의 규칙을 먼저 고친 뒤 옮긴다.

이 규칙은 `test/architecture_test.dart`가 검사한다.

- 검사가 실패하면 규칙에 맞게 코드를 고친다. 통과시키려고 "알려진 위반" 목록에 새 항목을 더하지 않는다.
- 규칙 자체를 바꿔야 하면 `docs/architecture/mobile.md`를 먼저 고치고, 검사를 그에 맞춘다.

## 아이콘

- 아이콘은 `MonoonIcon`으로 그린다. Material의 `Icons`를 섞어 쓰지 않는다.
- 필요한 아이콘이 없으면 [`assets/icons/README.md`](./assets/icons/README.md)의 순서대로 더한다.

## 테스트

- `test/`는 `lib/`와 같은 모양으로 둔다. `lib/features/map/screens/map_page.dart`의 테스트는 `test/features/map/screens/map_page_test.dart`다.
- 테스트는 서버와 기기 기능 없이 돌아가야 한다. 가짜는 `test/support/`에 둔다.
- 지도, 영상, 위치 확인 화면에는 끝나지 않는 움직임이 있어 `pumpAndSettle`을 쓸 수 없다. 필요한 만큼만 `pump`한다.
- 버그를 고칠 때는 실패하는 테스트로 먼저 재현한다.

## 검증

```bash
flutter analyze
flutter test
```

화면이나 기기 기능을 바꿨으면 시뮬레이터나 에뮬레이터에서도 확인하고, 확인하지 못한 것은 결과에 적는다.

## 문서

- 폴더 구조나 실행 방법이 바뀌면 [`README.md`](./README.md)를 같은 작업에서 고친다.
- 서버나 기기와 연결해 "아직 실제가 아닌 것"이 줄면 `README.md`의 표도 함께 고친다.
