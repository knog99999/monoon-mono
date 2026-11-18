import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 릴리스 빌드에 들어가는 Android 매니페스트.
///
/// `src/debug`와 `src/profile`의 매니페스트는 릴리스에 들어가지 않으므로,
/// 릴리스에서도 필요한 권한은 이 파일에 있어야 한다.
final _main = File('android/app/src/main/AndroidManifest.xml');

void main() {
  test('릴리스에서도 장소 태그의 가게를 불러올 수 있게 인터넷 권한이 있다', () {
    expect(
      _main.readAsStringSync(),
      contains(
        '<uses-permission android:name="android.permission.INTERNET" />',
      ),
    );
  });
}
