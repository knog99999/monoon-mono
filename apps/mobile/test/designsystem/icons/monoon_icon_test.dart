import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/designsystem/icons/icon_license.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';

ColorFilter _filterOf(WidgetTester tester) =>
    tester.widget<SvgPicture>(find.byType(SvgPicture)).colorFilter!;

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: child),
  ),
);

void main() {
  group('아이콘 파일', () {
    test('모든 아이콘의 파일이 앱에 들어 있다', () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      for (final icon in MonoonIcons.values) {
        final svg = await rootBundle.loadString(icon.asset);
        expect(svg, startsWith('<svg'), reason: icon.asset);
      }
    });

    test('아이콘 폴더에 쓰지 않는 파일이 없다', () {
      final files = Directory('assets/icons')
          .listSync()
          .whereType<File>()
          .map((file) => file.path.replaceAll(r'\', '/'))
          .where((path) => path.endsWith('.svg'))
          .toSet();

      expect(files, {for (final icon in MonoonIcons.values) icon.asset});
    });

    test('아이콘은 24 크기의 틀에 검은색 한 가지로 그려져 있다', () {
      // 색은 앱에서 입힌다. 파일에 다른 색이 섞여 있으면 입힌 색이 고르게 보이지 않는다.
      final color = RegExp(r'#[0-9a-fA-F]{3,8}\b');

      for (final icon in MonoonIcons.values) {
        final svg = File(icon.asset).readAsStringSync();

        expect(svg, contains('viewBox="0 0 24 24"'), reason: icon.asset);
        expect(
          color.allMatches(svg).map((match) => match.group(0)).toSet(),
          {'#000'},
          reason: icon.asset,
        );
      }
    });
  });

  group('아이콘을 쓰는 곳', () {
    test('화면에서 Material 아이콘을 섞어 쓰지 않는다', () {
      final material = RegExp(r'(?<![A-Za-z])Icons\.');
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));

      final mixed = [
        for (final file in files)
          if (material.hasMatch(file.readAsStringSync())) file.path,
      ];

      expect(mixed, isEmpty, reason: 'MonoonIcon을 쓴다.');
    });
  });

  group('출처 표시', () {
    test('아이콘의 출처와 라이선스가 앱의 라이선스 목록에 올라간다', () async {
      registerIconLicense();

      final entries = await LicenseRegistry.licenses
          .where((entry) => entry.packages.contains(iconLicenseName))
          .toList();
      final text = entries
          .expand((entry) => entry.paragraphs)
          .map((paragraph) => paragraph.text)
          .join('\n');

      expect(entries, isNotEmpty);
      expect(text, contains('Leonid Tsvetkov'));
      expect(text, contains('CC BY 4.0'));
      expect(text, contains('고친 내용'));
    });
  });

  group('아이콘 위젯', () {
    testWidgets('크기와 색을 주면 그대로 그린다', (tester) async {
      await _pump(
        tester,
        const MonoonIcon(MonoonIcons.heart, size: 30, color: Color(0xFFFF2E93)),
      );

      expect(tester.getSize(find.byType(MonoonIcon)), const Size.square(30));
      expect(
        _filterOf(tester),
        const ColorFilter.mode(Color(0xFFFF2E93), BlendMode.srcIn),
      );
    });

    testWidgets('크기와 색을 주지 않으면 둘러싼 아이콘 테마를 따른다', (tester) async {
      await _pump(
        tester,
        const IconTheme(
          data: IconThemeData(size: 18, color: Color(0xFF123456)),
          child: MonoonIcon(MonoonIcons.pin),
        ),
      );

      expect(tester.getSize(find.byType(MonoonIcon)), const Size.square(18));
      expect(
        _filterOf(tester),
        const ColorFilter.mode(Color(0xFF123456), BlendMode.srcIn),
      );
    });

    testWidgets('아이콘 테마가 흐리게 하면 그만큼 흐리게 그린다', (tester) async {
      await _pump(
        tester,
        const IconTheme(
          data: IconThemeData(color: Color(0xFF000000), opacity: 0.5),
          child: MonoonIcon(MonoonIcons.pin),
        ),
      );

      expect(
        _filterOf(tester),
        ColorFilter.mode(
          const Color(0xFF000000).withValues(alpha: 0.5),
          BlendMode.srcIn,
        ),
      );
    });

    testWidgets('버튼 안에 넣으면 버튼의 색을 받는다', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IconButton(
              onPressed: () {},
              color: const Color(0xFF00AA55),
              icon: const MonoonIcon(MonoonIcons.close),
            ),
          ),
        ),
      );

      expect(
        _filterOf(tester),
        const ColorFilter.mode(Color(0xFF00AA55), BlendMode.srcIn),
      );
    });

    testWidgets('읽을 말을 주면 화면 낭독이 읽고, 주지 않으면 읽지 않는다', (tester) async {
      final handle = tester.ensureSemantics();

      await _pump(
        tester,
        const MonoonIcon(MonoonIcons.lock, semanticLabel: '바꿀 수 없음'),
      );
      expect(find.bySemanticsLabel('바꿀 수 없음'), findsOneWidget);

      await _pump(tester, const MonoonIcon(MonoonIcons.lock));
      expect(find.bySemanticsLabel('바꿀 수 없음'), findsNothing);

      handle.dispose();
    });
  });
}
