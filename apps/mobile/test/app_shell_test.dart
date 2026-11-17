import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/app.dart';
import 'package:monoon/features/map/map_page.dart';
import 'package:monoon/shell/monoon_tab_bar.dart';
import 'package:monoon/theme/accent.dart';

Color _shutterBorderColor(WidgetTester tester) {
  final container = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(ShutterButton),
          matching: find.byType(Container),
        )
        .first,
  );
  final decoration = container.decoration! as BoxDecoration;
  return (decoration.border! as Border).top.color;
}

/// 화면 전환이 끝날 만큼 시간을 보낸다.
///
/// 지도에는 끝나지 않는 움직임이 있어서 pumpAndSettle을 쓸 수 없다.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('앱을 열면 지도 탭에서 시작하고 탭 네 개와 셔터가 보인다', (tester) async {
    await tester.pumpWidget(const MonoonApp());

    for (final tab in MonoonTab.values) {
      expect(
        find.descendant(
          of: find.byType(MonoonTabBar),
          matching: find.text(tab.label),
        ),
        findsOneWidget,
      );
    }
    expect(find.byType(ShutterButton), findsOneWidget);
    expect(find.byType(MapPage), findsOneWidget);
    expect(find.text('성수역 · 내 칸'), findsOneWidget);
  });

  testWidgets('탭을 누르면 그 탭의 화면으로 바뀐다', (tester) async {
    await tester.pumpWidget(const MonoonApp());

    await tester.tap(find.bySemanticsLabel('이웃'));
    await _settle(tester);

    expect(find.textContaining('이웃의 영상이 모일 자리'), findsOneWidget);
    expect(find.text('성수역 · 내 칸'), findsNothing);
  });

  testWidgets('다른 탭을 보는 동안에는 지도의 움직임이 멈춘다', (tester) async {
    await tester.pumpWidget(const MonoonApp());

    await tester.tap(find.bySemanticsLabel('이웃'));
    // 지도의 움직임이 계속 돌면 여기서 끝나지 않고 시간 초과가 난다.
    await tester.pumpAndSettle();

    expect(find.textContaining('이웃의 영상이 모일 자리'), findsOneWidget);
  });

  testWidgets('셔터를 누르면 찍기 화면이 열리고 닫을 수 있다', (tester) async {
    await tester.pumpWidget(const MonoonApp());

    await tester.tap(find.byType(ShutterButton));
    await _settle(tester);
    expect(find.textContaining('최대 5초 영상을 찍는 화면'), findsOneWidget);

    await tester.tap(find.byTooltip('닫기'));
    await _settle(tester);
    expect(find.textContaining('최대 5초 영상을 찍는 화면'), findsNothing);
  });

  testWidgets('강조 색의 기본값은 핑크이고, 프리셋을 고르면 셔터 테두리 색이 바뀐다', (tester) async {
    await tester.pumpWidget(const MonoonApp());
    expect(_shutterBorderColor(tester), AccentPreset.pink.color);

    await tester.tap(find.bySemanticsLabel('나'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('강조 색 민트'));
    await _settle(tester);

    expect(_shutterBorderColor(tester), AccentPreset.mint.color);
  });
}
