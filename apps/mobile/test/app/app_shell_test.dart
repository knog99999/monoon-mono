import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/app/app.dart';
import 'package:monoon/app/shell/monoon_tab_bar.dart';
import 'package:monoon/core/navigation/routes.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/data/sample/sample_notification_repository.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/designsystem/widgets/monoon_wordmark.dart';
import 'package:monoon/designsystem/widgets/glass_surface.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/entities/app_notification.dart';
import 'package:monoon/domain/failures/locate_failure.dart';
import 'package:monoon/features/map/screens/map_page.dart';
import 'package:monoon/features/map/screens/map_tab.dart';
import 'package:monoon/features/notifications/screens/notifications_tab.dart';
import 'package:monoon/features/social/screens/neighbors_tab.dart';
import 'package:monoon/features/viewing/screens/cell_screen.dart';

import '../support/fake_locator.dart';
import '../support/fake_overrides.dart';
import '../support/fake_playback.dart';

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

/// 카메라와 영상 재생 장치 없이 앱 전체를 띄운다.
Widget _app({
  FakePlaybacks? playbacks,
  FakeLocator? locator,
  SampleNotificationRepository? notifications,
}) => ProviderScope(
  overrides: fakeOverrides(
    playbackFactory: playbacks?.call,
    locator: locator,
    notifications: notifications,
  ),
  child: const MonoonApp(),
);

/// 앱을 띄우고 내 위치를 확인할 때까지 기다린다.
Future<void> _pumpApp(
  WidgetTester tester, {
  FakePlaybacks? playbacks,
  FakeLocator? locator,
  SampleNotificationRepository? notifications,
}) async {
  await tester.pumpWidget(
    _app(playbacks: playbacks, locator: locator, notifications: notifications),
  );
  // 위치를 확인하고, 그다음 차례에 저장소에서 동네를 받아 온다.
  await tester.pump();
  await tester.pump();
}

/// 셔터를 눌러 찍기 화면을 열고, 2초를 찍은 뒤 멈춘다.
Future<void> _record(WidgetTester tester) async {
  await tester.tap(find.byType(ShutterButton));
  await _settle(tester);
  await tester.tap(find.bySemanticsLabel('녹화 시작'));
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.tap(find.bySemanticsLabel('녹화 멈추기'));
  await _settle(tester);
}

/// 다른 앱에 갔다가 돌아온다.
Future<void> _comeBack(WidgetTester tester) async {
  // 실제 기기처럼 중간 상태를 차례로 거친다.
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  // 위치를 다시 확인하고, 칸이 바뀌었으면 새 동네를 받아 온다.
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

const _pangyo = MyPlace(
  cellId: '8830e1d8c9fffff',
  cellName: '삼평동',
  areaName: '삼평동',
);

void main() {
  testWidgets('앱을 열면 지도 탭에서 시작하고 탭 네 개와 셔터가 보인다', (tester) async {
    await _pumpApp(tester);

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
    await _pumpApp(tester);

    await tester.tap(find.bySemanticsLabel('이웃'));
    await _settle(tester);

    expect(find.text('아직 이웃이 없어요'), findsOneWidget);
    expect(find.text('성수역 · 내 칸'), findsNothing);
  });

  testWidgets('다른 탭을 보는 동안에는 지도의 움직임이 멈춘다', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.bySemanticsLabel('이웃'));
    // 지도의 움직임이 계속 돌면 여기서 끝나지 않고 시간 초과가 난다.
    await tester.pumpAndSettle();

    expect(find.text('아직 이웃이 없어요'), findsOneWidget);
  });

  testWidgets('셔터를 누르면 찍기 화면이 열리고 닫을 수 있다', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.byType(ShutterButton));
    await _settle(tester);
    expect(find.text('눌러서 찍기 · 최대 5초'), findsOneWidget);

    await tester.tap(find.byTooltip('닫기'));
    await _settle(tester);
    expect(find.text('눌러서 찍기 · 최대 5초'), findsNothing);
  });

  testWidgets('강조 색의 기본값은 핑크이고, 프리셋을 고르면 셔터 테두리 색이 바뀐다', (tester) async {
    await _pumpApp(tester);
    expect(_shutterBorderColor(tester), AccentPreset.pink.color);

    await tester.tap(find.bySemanticsLabel('나'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('강조 색 민트'));
    await _settle(tester);

    expect(_shutterBorderColor(tester), AccentPreset.mint.color);
  });

  group('찍어서 올리기', () {
    testWidgets('영상을 찍고 설명을 써서 올리면 지도의 내 칸에 올라간다', (tester) async {
      await _pumpApp(tester);
      expect(find.text('영상 86'), findsOneWidget);

      await _record(tester);
      expect(find.text('새 영상'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '방금 찍은 우리 동네');
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      // 지도로 돌아오고, 내 칸의 영상 개수가 하나 늘어 있다.
      expect(find.byType(MapPage), findsOneWidget);
      expect(find.text('새 영상'), findsNothing);
      expect(find.text('영상 87'), findsOneWidget);
      expect(find.text('영상 86'), findsNothing);
      expect(find.text('성수역 칸에 올라갔어요'), findsOneWidget);
    });

    testWidgets('올린 뒤 내 칸을 누르면 방금 올린 영상이 먼저 나오고 재생된다', (tester) async {
      final playbacks = FakePlaybacks();
      await _pumpApp(tester, playbacks: playbacks);

      await _record(tester);
      await tester.enterText(find.byType(TextField), '방금 찍은 우리 동네');
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      await tester.tap(find.text('성수역 · 내 칸'));
      await _settle(tester);
      // 칸 화면은 칸의 구분값으로 영상을 찾은 뒤 재생을 준비하므로 한 프레임 더 걸린다.
      await tester.pump();

      expect(find.text('나님'), findsOneWidget);
      expect(find.text('방금 찍은 우리 동네'), findsOneWidget);
      expect(find.text('최근 24시간 · 영상 87개'), findsOneWidget);

      // 찍어 둔 파일을 재생한다.
      expect(playbacks.created.single.filePath, '/fake/video.mp4');
      expect(playbacks.created.single.played, 1);
      expect(
        find.byKey(const Key('fake-playback-/fake/video.mp4')),
        findsOneWidget,
      );
    });

    testWidgets('장소를 붙여 올리면 영상 화면의 설명 아래에 장소가 보인다', (tester) async {
      await _pumpApp(tester);

      await _record(tester);
      await tester.tap(find.text('장소 추가'));
      await _settle(tester);
      await tester.tap(find.text('골목 빵집'));
      await _settle(tester);
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      await tester.tap(find.text('성수역 · 내 칸'));
      await _settle(tester);
      await tester.pump();

      expect(find.text('나님'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('장소 골목 빵집')), findsOneWidget);
    });

    testWidgets('다른 탭에서 올려도 지도로 돌아온다', (tester) async {
      await _pumpApp(tester);
      await tester.tap(find.bySemanticsLabel('나'));
      await _settle(tester);

      await _record(tester);
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      expect(find.text('성수역 · 내 칸'), findsOneWidget);
      expect(find.text('영상 87'), findsOneWidget);
    });

    testWidgets('설명 쓰는 화면에서 다시 찍기를 누르면 찍기 화면으로 돌아간다', (tester) async {
      await _pumpApp(tester);

      await _record(tester);
      await tester.tap(find.byTooltip('다시 찍기'));
      await _settle(tester);

      expect(find.text('눌러서 찍기 · 최대 5초'), findsOneWidget);
      expect(find.text('새 영상'), findsNothing);
    });

    testWidgets('찍다가 그만두면 아무것도 올라가지 않는다', (tester) async {
      await _pumpApp(tester);

      await _record(tester);
      await tester.tap(find.byTooltip('다시 찍기'));
      await _settle(tester);
      await tester.tap(find.byTooltip('닫기'));
      await _settle(tester);

      expect(find.byType(MapPage), findsOneWidget);
      expect(find.text('영상 86'), findsOneWidget);
      expect(find.text('성수역 칸에 올라갔어요'), findsNothing);
    });
  });

  group('알림', () {
    NeighborNotification unread() => NeighborNotification(
      id: 'n',
      receivedAt: DateTime.now(),
      actorId: 'sample-user-J',
      actorName: 'J',
    );

    testWidgets('읽지 않은 알림이 있으면 알림 탭에 점이 찍히고, 알림 탭을 열면 사라진다', (tester) async {
      final notifications = SampleNotificationRepository(seed: false)
        ..receive(unread());
      await _pumpApp(tester, notifications: notifications);

      expect(find.byKey(const Key('tab-badge')), findsOneWidget);
      expect(find.bySemanticsLabel('알림, 새 소식 있음'), findsOneWidget);

      await tester.tap(find.text('알림'));
      await _settle(tester);

      expect(find.byType(NotificationsTab), findsOneWidget);
      expect(find.text('J님이 나를 이웃으로 추가했어요'), findsOneWidget);
      expect(find.byKey(const Key('tab-badge')), findsNothing);
    });

    testWidgets('알림에서 연 영상을 보는 동안 온 알림은 읽지 않은 채로 남고, 목록으로 돌아오면 읽는다', (
      tester,
    ) async {
      final notifications = SampleNotificationRepository(seed: false)
        ..receive(
          HotCellNotification(
            id: 'hot',
            receivedAt: DateTime.now(),
            read: true,
            cellId: 'sample-se',
            cellName: '한강공원',
          ),
        );
      await _pumpApp(tester, notifications: notifications);
      await tester.tap(find.text('알림'));
      await _settle(tester);

      await tester.tap(find.text('한강공원 칸에 영상이 몰리고 있어요'));
      await _settle(tester);
      expect(find.byType(CellScreen), findsOneWidget);

      // 영상을 보는 동안 새 알림이 온다. 목록은 영상에 가려져 보이지 않는다.
      notifications.receive(unread());
      await tester.pump();
      await tester.pump();
      expect(
        (await notifications.watch().first).firstWhere((n) => n.id == 'n').read,
        isFalse,
      );

      // 목록으로 돌아오면 그때 읽은 것으로 치고, 새 알림으로 구분한다.
      await tester.tap(find.byTooltip('지도로 돌아가기'));
      await _settle(tester);
      expect(find.byType(CellScreen), findsNothing);
      expect((await notifications.watch().first).every((n) => n.read), isTrue);
      expect(find.bySemanticsLabel(RegExp('^새 알림, J님')), findsOneWidget);
    });

    testWidgets('다른 탭을 보는 동안 온 알림은 읽지 않은 채로 남아 점이 찍힌다', (tester) async {
      final notifications = SampleNotificationRepository(seed: false);
      await _pumpApp(tester, notifications: notifications);
      expect(find.byKey(const Key('tab-badge')), findsNothing);

      notifications.receive(unread());
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('tab-badge')), findsOneWidget);
      expect((await notifications.watch().first).single.read, isFalse);
    });
  });

  testWidgets('지도 탭은 왼쪽 위에 워드마크를 두고, 지도와 칸은 그 아래부터 채운다', (tester) async {
    await _pumpApp(tester);

    final wordmark = tester.getRect(find.byType(MonoonWordmark));
    final header = tester.getRect(find.byType(MapHeader));
    final map = tester.getRect(find.byType(MapPage));

    expect(wordmark.left, lessThan(header.width / 4));
    expect(header.contains(wordmark.center), isTrue);
    expect(map.top, closeTo(header.bottom, 0.5));
    // 동 이름과 "최근 24시간"을 띄우던 바는 없다.
    expect(find.text('최근 24시간'), findsNothing);
  });

  group('떠 있는 하단 바', () {
    testWidgets('지도는 바 뒤까지 이어진다', (tester) async {
      await _pumpApp(tester);

      final map = tester.getRect(find.byType(MapPage));
      final bar = tester.getRect(find.byType(GlassSurface).last);
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;

      expect(map.bottom, screen.height);
      expect(bar.top, lessThan(map.bottom));
      expect(bar.bottom, lessThan(screen.height));
    });

    testWidgets('내 칸의 이름은 바에 가려지지 않는다', (tester) async {
      await _pumpApp(tester);

      final bar = tester.getRect(find.byType(GlassSurface).last);
      final myCell = tester.getRect(find.text('성수역 · 내 칸'));

      expect(myCell.bottom, lessThan(bar.top));
    });

    testWidgets('다른 탭의 내용은 바 위에서 끝난다', (tester) async {
      await _pumpApp(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(MonoonTabBar),
          matching: find.text('이웃'),
        ),
      );
      await _settle(tester);

      final bar = tester.getRect(find.byType(GlassSurface).last);
      final page = tester.getRect(find.byType(NeighborsTab));

      expect(page.bottom, lessThanOrEqualTo(bar.top));
    });
  });

  group('경로', () {
    testWidgets('밖에서 칸의 영상으로 바로 들어오면, 위치를 확인한 뒤 그 칸이 열린다', (tester) async {
      // 알림을 눌러 앱이 열리는 것처럼, 처음 경로가 칸의 영상이다.
      tester.binding.platformDispatcher.defaultRouteNameTestValue = Routes.cell(
        'sample-se',
      );
      addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
      );
      final locator = FakeLocator()..gate = Completer<void>();
      await _pumpApp(tester, locator: locator);

      // 위치를 확인하는 동안에는 어떤 화면도 보이지 않는다.
      expect(find.byType(MonoonWordmark), findsOneWidget);
      expect(find.byType(CellScreen), findsNothing);

      locator.gate!.complete();
      // 확인 화면의 워드마크(SVG)를 불러오는 차례가 하나 더 있다.
      await tester.pump();
      await _settle(tester);

      expect(find.byType(CellScreen), findsOneWidget);
      expect(find.text('한강공원 칸'), findsOneWidget);
    });

    testWidgets('밖에서 칸의 영상으로 바로 들어와도, 닫으면 지도로 돌아온다', (tester) async {
      tester.binding.platformDispatcher.defaultRouteNameTestValue = Routes.cell(
        'sample-se',
      );
      addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
      );
      await _pumpApp(tester);
      await _settle(tester);
      expect(find.byType(CellScreen), findsOneWidget);

      await tester.tap(find.byTooltip('지도로 돌아가기'));
      await _settle(tester);

      expect(find.byType(CellScreen), findsNothing);
      expect(find.byType(MapPage), findsOneWidget);
    });

    testWidgets('실제 위치의 내 칸으로 바로 들어와도 그 칸의 영상이 열린다', (tester) async {
      tester.binding.platformDispatcher.defaultRouteNameTestValue = Routes.cell(
        _pangyo.cellId,
      );
      addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
      );
      await _pumpApp(tester, locator: FakeLocator(place: _pangyo));
      await _settle(tester);

      expect(find.byType(CellScreen), findsOneWidget);
      expect(find.text('삼평동 칸'), findsOneWidget);
    });

    testWidgets('칸의 영상을 닫으면 지도로 돌아온다', (tester) async {
      await _pumpApp(tester);

      await tester.tap(find.text('성수역 · 내 칸'));
      await _settle(tester);
      expect(find.byType(CellScreen), findsOneWidget);

      await tester.tap(find.byTooltip('지도로 돌아가기'));
      await _settle(tester);

      expect(find.byType(CellScreen), findsNothing);
      expect(find.byType(MapPage), findsOneWidget);
    });

    test('칸의 구분값에 경로에 쓸 수 없는 글자가 있어도 경로가 깨지지 않는다', () {
      expect(Routes.cell('8830e1d8c9fffff'), '/cells/8830e1d8c9fffff');
      expect(Routes.cell('a/b c'), '/cells/a%2Fb%20c');
    });

    test('한 사람의 영상 경로에는 처음 볼 영상과 댓글 창을 열어 둘지를 붙인다', () {
      expect(Routes.person('a/b'), '/people/a%2Fb');
      expect(Routes.person('a', videoId: 'v 1'), '/people/a?video=v+1');
      expect(
        Routes.person('a', videoId: 'v', showComments: true),
        '/people/a?video=v&comments=1',
      );
    });
  });

  group('상태바', () {
    /// 지금 상태바에 쓰인 아이콘의 밝기.
    Brightness? statusBarIcons() =>
        SystemChrome.latestStyle?.statusBarIconBrightness;

    testWidgets('앱을 여는 화면과 지도에서는 흰 바탕 위라 검은 아이콘을 쓴다', (tester) async {
      final locator = FakeLocator()..gate = Completer<void>();
      await _pumpApp(tester, locator: locator);
      expect(find.byType(MonoonWordmark), findsOneWidget);
      expect(statusBarIcons(), Brightness.dark);

      locator.gate!.complete();
      // 확인 화면의 워드마크(SVG)를 불러오는 차례가 하나 더 있다.
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.byType(MapPage), findsOneWidget);
      expect(statusBarIcons(), Brightness.dark);
    });

    testWidgets('영상을 보는 동안에는 흰 아이콘을 쓰고, 닫으면 다시 검은 아이콘으로 돌아온다', (tester) async {
      await _pumpApp(tester);

      await tester.tap(find.text('성수역 · 내 칸'));
      await _settle(tester);
      expect(find.byType(CellScreen), findsOneWidget);
      expect(statusBarIcons(), Brightness.light);

      await tester.tap(find.byTooltip('지도로 돌아가기'));
      await _settle(tester);
      expect(find.byType(MapPage), findsOneWidget);
      expect(statusBarIcons(), Brightness.dark);
    });
    testWidgets('찍는 동안에는 흰 아이콘을 쓰고, 닫으면 다시 검은 아이콘으로 돌아온다', (tester) async {
      await _pumpApp(tester);

      await tester.tap(find.byType(ShutterButton));
      await _settle(tester);
      expect(statusBarIcons(), Brightness.light);

      await tester.tap(find.byTooltip('닫기'));
      await _settle(tester);
      expect(statusBarIcons(), Brightness.dark);
    });
  });

  group('내 위치', () {
    testWidgets('위치를 확인하는 동안에는 지도와 탭을 보여주지 않는다', (tester) async {
      final locator = FakeLocator()..gate = Completer<void>();
      await _pumpApp(tester, locator: locator);

      expect(find.byType(MonoonWordmark), findsOneWidget);
      expect(find.byType(MapPage), findsNothing);
      expect(find.byType(MonoonTabBar), findsNothing);

      locator.gate!.complete();
      // 확인 화면의 워드마크(SVG)를 불러오는 차례가 하나 더 있어서, 한 프레임 더 지나야 지도가 나온다.
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.byType(MapPage), findsOneWidget);
      expect(find.byType(MonoonTabBar), findsOneWidget);
    });

    testWidgets('위치를 알 수 없으면 이유를 안내하고, 지도도 셔터도 보여주지 않는다', (tester) async {
      await _pumpApp(
        tester,
        locator: FakeLocator(problem: LocateProblem.permissionDenied),
      );

      expect(find.text('위치를 쓸 수 없어요'), findsOneWidget);
      expect(find.byType(MapPage), findsNothing);
      expect(find.byType(ShutterButton), findsNothing);
    });

    testWidgets('내가 있는 칸의 이름을 지도에 보여준다', (tester) async {
      await _pumpApp(tester, locator: FakeLocator(place: _pangyo));

      // 동 이름 바는 없고, 내 칸 이름으로 보여준다.
      expect(find.text('삼평동 · 내 칸'), findsOneWidget);
      expect(find.text('성수역 · 내 칸'), findsNothing);
    });

    testWidgets('영상은 내가 있는 칸에 올라간다', (tester) async {
      await _pumpApp(tester, locator: FakeLocator(place: _pangyo));

      await _record(tester);
      expect(find.text('삼평동 칸'), findsOneWidget);
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      expect(find.text('삼평동 칸에 올라갔어요'), findsOneWidget);
      expect(find.text('영상 87'), findsOneWidget);
    });

    testWidgets('다른 칸으로 옮긴 뒤 앱으로 돌아오면 새 칸을 가운데 둔 지도로 바뀐다', (tester) async {
      final locator = FakeLocator();
      await _pumpApp(tester, locator: locator);

      // 성수에서 영상을 하나 올린다.
      await _record(tester);
      await tester.tap(find.text('올리기'));
      await _settle(tester);
      expect(find.text('영상 87'), findsOneWidget);

      // 판교로 옮긴 뒤 앱으로 돌아온다.
      locator.place = _pangyo;
      await _comeBack(tester);

      expect(find.text('삼평동 · 내 칸'), findsOneWidget);
      expect(find.text('성수역 · 내 칸'), findsNothing);
      // 성수에서 올린 영상은 판교 칸에 끼워 넣지 않는다.
      expect(find.text('영상 86'), findsOneWidget);
    });

    testWidgets('찍은 뒤 설명을 쓰는 동안 칸이 바뀌어도, 영상은 찍은 칸에 올라간다', (tester) async {
      final locator = FakeLocator();
      await _pumpApp(tester, locator: locator);

      // 성수에서 찍고, 설명을 쓰는 화면에서 판교로 옮긴 뒤 앱으로 돌아온다.
      await _record(tester);
      locator.place = _pangyo;
      await _comeBack(tester);

      // 찍은 칸은 그대로 성수다.
      expect(find.text('성수역 칸'), findsOneWidget);
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      expect(find.text('성수역 칸에 올라갔어요'), findsOneWidget);
      // 지금 있는 판교 칸에는 끼워 넣지 않는다.
      expect(find.text('삼평동 · 내 칸'), findsOneWidget);
      expect(find.text('영상 86'), findsOneWidget);

      // 성수로 돌아오면 거기서 찍은 영상이 내 칸에 보인다.
      locator.place = samplePlace;
      await _comeBack(tester);
      expect(find.text('성수역 · 내 칸'), findsOneWidget);
      expect(find.text('영상 87'), findsOneWidget);
    });

    testWidgets('찍기 화면을 연 채로 칸이 바뀌면, 새 칸에서 찍은 영상으로 올라간다', (tester) async {
      final locator = FakeLocator();
      await _pumpApp(tester, locator: locator);

      await tester.tap(find.byType(ShutterButton));
      await _settle(tester);
      expect(find.text('성수역 칸에 올라가요'), findsOneWidget);

      // 찍기 전에 판교로 옮긴 뒤 앱으로 돌아온다.
      locator.place = _pangyo;
      await _comeBack(tester);
      expect(find.text('삼평동 칸에 올라가요'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('녹화 시작'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.bySemanticsLabel('녹화 멈추기'));
      await _settle(tester);

      expect(find.text('삼평동 칸'), findsOneWidget);
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      expect(find.text('삼평동 칸에 올라갔어요'), findsOneWidget);
      expect(find.text('삼평동 · 내 칸'), findsOneWidget);
      expect(find.text('영상 87'), findsOneWidget);
    });
  });
}
