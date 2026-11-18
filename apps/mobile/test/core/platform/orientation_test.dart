import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/core/platform/orientation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('앱 코드가 기기에 세로 방향만 허용하도록 요청한다', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await lockToPortrait();

    final request = calls.singleWhere(
      (call) => call.method == 'SystemChrome.setPreferredOrientations',
    );
    expect(request.arguments, ['DeviceOrientation.portraitUp']);
  });

  // 앱 코드의 요청은 실행된 뒤에 적용된다. 앱이 뜨는 순간과 시작 화면은
  // 각 플랫폼의 설정 파일이 정하므로, 그 파일도 세로만 허용하는지 확인한다.
  test('iOS 설정이 폰에서 세로 방향만 허용한다', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final phone = RegExp(
      r'<key>UISupportedInterfaceOrientations</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist)!.group(1)!;

    expect(phone, contains('UIInterfaceOrientationPortrait'));
    expect(phone, isNot(contains('Landscape')));
  });

  test('iOS 설정이 태블릿에서도 가로 방향을 허용하지 않는다', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final tablet = RegExp(
      r'<key>UISupportedInterfaceOrientations~ipad</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist)!.group(1)!;

    expect(tablet, isNot(contains('Landscape')));
  });

  test('Android 설정이 세로 방향으로 고정한다', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(manifest, contains('android:screenOrientation="portrait"'));
  });
}
