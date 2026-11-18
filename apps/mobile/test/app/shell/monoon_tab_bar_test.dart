import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/app/shell/monoon_tab_bar.dart';
import 'package:monoon/designsystem/widgets/glass_surface.dart';
import 'package:monoon/designsystem/widgets/liquid_lens.dart';
import 'package:monoon/designsystem/widgets/monoon_avatar.dart';

import '../../support/test_app.dart';

const _screen = Size(390, 800);

/// 화면 아래에 탭바만 놓고 띄운다. [systemInset]은 홈 표시줄 같은 기기의 아래쪽 영역이다.
Future<List<MonoonTab>> _pump(
  WidgetTester tester, {
  MonoonTab current = MonoonTab.map,
  double systemInset = 0,
  VoidCallback? onShutter,
}) async {
  final selected = <MonoonTab>[];
  await pumpScreen(
    tester,
    MediaQuery(
      data: MediaQueryData(
        size: _screen,
        viewPadding: EdgeInsets.only(bottom: systemInset),
        padding: EdgeInsets.only(bottom: systemInset),
      ),
      child: Scaffold(
        extendBody: true,
        body: const ColoredBox(color: Color(0xFF88AACC)),
        bottomNavigationBar: MonoonTabBar(
          current: current,
          onSelected: selected.add,
          onShutter: onShutter ?? () {},
        ),
      ),
    ),
    size: _screen,
  );
  return selected;
}

/// 고른 탭을 바깥에서 바꿀 수 있게 탭바를 띄운다. 탭을 고르면 그대로 반영한다.
Future<List<MonoonTab>> _pumpLive(
  WidgetTester tester, {
  MonoonTab initial = MonoonTab.map,
  bool reduceMotion = false,
}) async {
  final selected = <MonoonTab>[];
  var current = initial;
  await pumpScreen(
    tester,
    StatefulBuilder(
      builder: (context, setState) => Scaffold(
        extendBody: true,
        body: const ColoredBox(color: Color(0xFF88AACC)),
        bottomNavigationBar: MonoonTabBar(
          current: current,
          onSelected: (tab) {
            selected.add(tab);
            setState(() => current = tab);
          },
          onShutter: () {},
        ),
      ),
    ),
    size: _screen,
    reduceMotion: reduceMotion,
  );
  return selected;
}

/// 고른 탭 뒤에 깔린 바탕의 자리.
Rect _selection(WidgetTester tester) =>
    tester.getRect(find.byKey(const ValueKey('tab-selection')));

/// 탭 글자의 가로 가운데.
double _tabCenter(WidgetTester tester, MonoonTab tab) =>
    tester.getCenter(find.text(tab.label)).dx;

/// 진동을 요청한 기록. 각 값은 진동의 종류다.
List<String> _recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call.arguments as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return calls;
}

void main() {
  const screen = _screen;

  group('모양', () {
    testWidgets('화면 끝에 붙지 않고 좌우와 아래에 틈을 두고 떠 있다', (tester) async {
      await _pump(tester);

      final bar = tester.getRect(find.byType(GlassSurface));

      expect(bar.left, MonoonTabBar.sideGap);
      expect(bar.right, screen.width - MonoonTabBar.sideGap);
      expect(bar.height, MonoonTabBar.barHeight);
      expect(bar.bottom, screen.height - MonoonTabBar.minBottomGap);
    });

    testWidgets('아이폰에서는 홈 표시줄 영역에 조금 걸치게 띄운다', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await _pump(tester, systemInset: 34);

      final bar = tester.getRect(find.byType(GlassSurface));
      final gap = screen.height - bar.bottom;
      debugDefaultTargetPlatformOverride = null;

      expect(gap, greaterThan(MonoonTabBar.minBottomGap));
      expect(gap, lessThan(34));
    });

    testWidgets('안드로이드에서는 시스템 내비게이션 바와 겹치지 않게 그 위에 띄운다', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      // 버튼 세 개짜리 내비게이션 바의 높이.
      await _pump(tester, systemInset: 48);

      final bar = tester.getRect(find.byType(GlassSurface));
      final gap = screen.height - bar.bottom;
      debugDefaultTargetPlatformOverride = null;

      expect(gap, 48 + MonoonTabBar.systemBarGap);
    });

    testWidgets('유리 표면으로 그리고 모서리는 반원이다', (tester) async {
      await _pump(tester);

      final glass = tester.widget<GlassSurface>(find.byType(GlassSurface));
      expect(
        glass.borderRadius,
        BorderRadius.circular(MonoonTabBar.barHeight / 2),
      );
    });

    testWidgets('탭 네 개와 셔터가 바 안에 들어 있다', (tester) async {
      await _pump(tester);
      final bar = tester.getRect(find.byType(GlassSurface));

      for (final tab in MonoonTab.values) {
        final label = tester.getRect(find.text(tab.label));
        expect(bar.contains(label.topLeft), isTrue, reason: tab.label);
        expect(bar.contains(label.bottomRight), isTrue, reason: tab.label);
      }
      final shutter = tester.getRect(find.byType(ShutterButton));
      expect(bar.contains(shutter.topLeft), isTrue);
      expect(bar.contains(shutter.bottomRight), isTrue);
      expect(shutter.center.dx, closeTo(screen.width / 2, 0.5));
    });
  });

  group('고르기', () {
    testWidgets('탭을 누르면 그 탭을 알려준다', (tester) async {
      final selected = await _pump(tester);

      await tester.tap(find.text('이웃'));
      await tester.tap(find.text('나'));

      expect(selected, [MonoonTab.neighbors, MonoonTab.me]);
    });

    testWidgets('글자 옆의 빈 곳을 눌러도 그 탭이 골라진다', (tester) async {
      final selected = await _pump(tester);
      final label = tester.getRect(find.text('알림'));

      await tester.tapAt(label.center + const Offset(24, -20));

      expect(selected, [MonoonTab.alerts]);
    });

    testWidgets('탭마다 누를 수 있는 자리가 48 이상이다', (tester) async {
      await _pump(tester);

      for (final tab in MonoonTab.values) {
        final size = tester.getSize(
          find
              .ancestor(
                of: find.text(tab.label),
                matching: find.byType(GestureDetector),
              )
              .first,
        );
        expect(size.width, greaterThanOrEqualTo(48), reason: tab.label);
        expect(size.height, greaterThanOrEqualTo(48), reason: tab.label);
      }
    });

    testWidgets('고른 탭만 진한 색이고, 그 뒤에 회색 바탕이 깔린다', (tester) async {
      await _pump(tester, current: MonoonTab.alerts);

      Color textColorOf(MonoonTab tab) =>
          tester.widget<Text>(find.text(tab.label)).style!.color!;

      expect(textColorOf(MonoonTab.alerts), isNot(textColorOf(MonoonTab.map)));
      expect(
        _selection(tester).center.dx,
        closeTo(_tabCenter(tester, MonoonTab.alerts), 1),
      );
      expect(find.byKey(const ValueKey('tab-selection')), findsOneWidget);
    });

    testWidgets('셔터를 누르면 찍기를 시작한다', (tester) async {
      var pressed = 0;
      await _pump(tester, onShutter: () => pressed++);

      await tester.tap(find.byType(ShutterButton));

      expect(pressed, 1);
    });
  });

  group('고른 탭의 움직임', () {
    testWidgets('다른 탭을 누르면 바탕이 그 탭까지 미끄러져 간다', (tester) async {
      await _pumpLive(tester);
      final start = _selection(tester).center.dx;
      final target = _tabCenter(tester, MonoonTab.alerts);

      await tester.tap(find.text('알림'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      // 아직 가는 중이다.
      final midway = tester.getCenter(find.byType(LiquidLens)).dx;
      expect(midway, greaterThan(start));
      expect(midway, lessThan(target));

      await tester.pumpAndSettle();
      expect(_selection(tester).center.dx, closeTo(target, 1));
    });

    testWidgets('관성으로 목표를 살짝 지나쳤다가 돌아온다', (tester) async {
      await _pumpLive(tester);
      final target = _tabCenter(tester, MonoonTab.me);

      await tester.tap(find.text('나'));
      var farthest = 0.0;
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final x = _selection(tester).center.dx;
        if (x > farthest) farthest = x;
      }
      await tester.pumpAndSettle();

      expect(farthest, greaterThan(target + 1));
      expect(_selection(tester).center.dx, closeTo(target, 1));
    });

    testWidgets('움직이는 동안 렌즈로 부풀어 바 위아래로 나오고, 빠를수록 가로로 늘어난다', (tester) async {
      await _pumpLive(tester);
      final bar = tester.getRect(find.byType(GlassSurface));
      final resting = _selection(tester);

      await tester.tap(find.text('나'));
      var widest = 0.0;
      var tallest = 0.0;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final finder = find.byType(LiquidLens);
        if (finder.evaluate().isEmpty) continue;
        final lens = tester.getRect(finder);
        if (lens.width > widest) widest = lens.width;
        if (lens.height > tallest) tallest = lens.height;
      }

      expect(tallest, greaterThan(bar.height));
      expect(widest, greaterThan(resting.width * 1.4));
    });

    testWidgets('멈추면 렌즈가 가라앉아 다시 회색 바탕이 된다', (tester) async {
      await _pumpLive(tester);

      await tester.tap(find.text('이웃'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(find.byType(LiquidLens), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byType(LiquidLens), findsNothing);
      final opacity = tester.widget<Opacity>(
        find.byKey(const ValueKey('tab-selection')),
      );
      expect(opacity.opacity, 1);
    });

    testWidgets('탭을 옮기면 렌즈가 금방 회색 바탕으로 돌아온다', (tester) async {
      await _pumpLive(tester);

      // 가장 먼 탭으로 옮겨도 0.5초 안에 렌즈가 사라진다.
      await tester.tap(find.text('나'));
      await tester.pump();
      var shown = Duration.zero;
      while (shown < const Duration(seconds: 2)) {
        await tester.pump(const Duration(milliseconds: 16));
        shown += const Duration(milliseconds: 16);
        if (find.byType(LiquidLens).evaluate().isEmpty &&
            shown > const Duration(milliseconds: 48)) {
          break;
        }
      }

      expect(shown, lessThan(const Duration(milliseconds: 500)));
    });

    testWidgets('바를 끌면 바탕이 손가락을 따라오고, 놓은 곳에서 가장 가까운 탭이 골라진다', (tester) async {
      final selected = await _pumpLive(tester);
      final from = tester.getCenter(find.text('지도'));
      final to = tester.getCenter(find.text('알림'));

      final gesture = await tester.startGesture(from);
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveTo(to + const Offset(6, 0));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      // 손가락을 따라와 있다.
      expect(tester.getCenter(find.byType(LiquidLens)).dx, closeTo(to.dx, 12));

      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected, [MonoonTab.alerts]);
      expect(_selection(tester).center.dx, closeTo(to.dx, 1));
    });

    testWidgets('셔터 위에서 놓으면 가까운 탭으로 간다', (tester) async {
      final selected = await _pumpLive(tester);
      final shutter = tester.getCenter(find.byType(ShutterButton));

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('지도')),
      );
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveTo(shutter - const Offset(4, 0));
      await tester.pump(const Duration(milliseconds: 200));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected, [MonoonTab.neighbors]);
    });

    testWidgets('기기에서 움직임 줄이기를 켜면 바로 옮겨 가고 렌즈도 없다', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpLive(tester, reduceMotion: true);

      await tester.tap(find.text('나'));
      await tester.pump();

      expect(find.byType(LiquidLens), findsNothing);
      expect(
        _selection(tester).center.dx,
        closeTo(_tabCenter(tester, MonoonTab.me), 1),
      );
    });
  });

  group('취소', () {
    testWidgets('다른 탭을 누른 채 시스템이 터치를 취소하면, 그 탭으로 바꾸지 않고 원래 탭으로 돌아간다', (
      tester,
    ) async {
      final selected = await _pumpLive(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('나')),
      );
      // 누른 채 렌즈가 그 탭까지 가기를 기다린다.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.cancel();
      await tester.pumpAndSettle();

      expect(selected, isEmpty);
      expect(
        _selection(tester).center.dx,
        closeTo(_tabCenter(tester, MonoonTab.map), 1),
      );
      expect(find.byType(LiquidLens), findsNothing);
    });

    testWidgets('끄는 도중에 취소되면 탭을 바꾸지 않는다', (tester) async {
      final selected = await _pumpLive(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('지도')),
      );
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.cancel();
      await tester.pumpAndSettle();

      expect(selected, isEmpty);
      expect(
        _selection(tester).center.dx,
        closeTo(_tabCenter(tester, MonoonTab.map), 1),
      );
    });
  });

  group('키보드', () {
    testWidgets('외장 키보드로 탭에 포커스를 옮기고 고를 수 있다', (tester) async {
      final selected = await _pumpLive(tester);

      // 지도 → 이웃 → (셔터) → 알림 순서로 포커스가 옮겨 간다.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(selected, [MonoonTab.neighbors]);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(selected, [MonoonTab.neighbors, MonoonTab.alerts]);
    });

    testWidgets('포커스가 간 탭은 눈에 보이게 표시한다', (tester) async {
      await _pumpLive(tester);
      Finder ring() => find.byKey(const ValueKey('tab-focus'));
      expect(ring(), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      expect(ring(), findsOneWidget);
      expect(
        tester.getCenter(ring()).dx,
        closeTo(_tabCenter(tester, MonoonTab.map), 1),
      );
    });
  });

  group('햅틱', () {
    testWidgets('탭을 누르면 가볍게 진동한다', (tester) async {
      await _pumpLive(tester);
      final haptics = _recordHaptics(tester);

      await tester.tap(find.text('이웃'));
      await tester.pumpAndSettle();

      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('끄는 동안 다른 탭 위로 넘어갈 때마다 진동한다', (tester) async {
      await _pumpLive(tester);
      final haptics = _recordHaptics(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('지도')),
      );
      // 지도 → 이웃 → 알림 → 나. 셔터 칸은 탭이 아니라 세지 않는다.
      final end = tester.getCenter(find.text('나')).dx;
      var x = tester.getCenter(find.text('지도')).dx;
      while (x < end) {
        x += 8;
        await gesture.moveBy(const Offset(8, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      expect(
        haptics.where((type) => type == 'HapticFeedbackType.selectionClick'),
        hasLength(3),
      );
    });

    testWidgets('셔터를 누르면 조금 더 분명하게 진동한다', (tester) async {
      await _pumpLive(tester);
      final haptics = _recordHaptics(tester);

      await tester.tap(find.byType(ShutterButton));

      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });
  });

  group('나 탭', () {
    testWidgets('아이콘 대신 프로필 사진 자리에 빈 아바타를 보여준다', (tester) async {
      await _pump(tester);

      final avatar = find.descendant(
        of: find.byType(MonoonTabBar),
        matching: find.byType(MonoonAvatar),
      );
      expect(avatar, findsOneWidget);
      expect(tester.widget<MonoonAvatar>(avatar).image, isNull);
      expect(
        tester.getCenter(avatar).dx,
        closeTo(_tabCenter(tester, MonoonTab.me), 1),
      );
    });
  });

  testWidgets('바 옆의 틈을 누르면 뒤의 화면이 받는다', (tester) async {
    var behind = 0;
    await pumpScreen(
      tester,
      Scaffold(
        extendBody: true,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => behind++,
          child: const SizedBox.expand(),
        ),
        bottomNavigationBar: MonoonTabBar(
          current: MonoonTab.map,
          onSelected: (_) {},
          onShutter: () {},
        ),
      ),
      size: screen,
    );
    final bar = tester.getRect(find.byType(GlassSurface));

    // 바의 왼쪽 틈. 칸이 여기까지 이어져 있으므로 눌리면 칸이 받아야 한다.
    await tester.tapAt(Offset(bar.left / 2, bar.center.dy));

    expect(behind, 1);
  });
}
