import 'package:flutter/services.dart';

/// 앱을 세로 화면으로 고정한다.
///
/// 결정의 정본은 `docs/ui-design/screens.md`다.
/// iOS의 `Info.plist`와 Android의 `AndroidManifest.xml`에도 같은 설정이 있다.
/// 그쪽은 앱이 뜨는 순간부터 적용되고, 여기는 실행 중에 방향이 바뀌지 않게 한다.
Future<void> lockToPortrait() {
  return SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
}
