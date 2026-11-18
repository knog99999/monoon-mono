import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/designsystem/widgets/monoon_wordmark.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/failures/locate_failure.dart';
import 'package:monoon/features/location/screens/location_gate.dart';

import '../../../support/fake_locator.dart';
import '../../../support/test_app.dart';

const _seongsu = MyPlace(
  cellId: 'cell-seongsu',
  cellName: '성수역',
  areaName: '성수2가',
);
const _pangyo = MyPlace(
  cellId: 'cell-pangyo',
  cellName: '삼평동',
  areaName: '삼평동',
);

/// 위치를 확인한 뒤의 화면 대신, 알려준 곳의 이름을 보여준다.
Future<List<MyPlace>> _pumpGate(
  WidgetTester tester,
  FakeLocator locator,
) async {
  final places = <MyPlace>[];
  await pumpScreen(
    tester,
    LocationGate(
      locator: locator,
      onPlaceChanged: places.add,
      builder: (context) => Scaffold(body: Text('지도: ${places.last.cellName}')),
    ),
  );
  return places;
}

/// 다른 앱에 갔다가 돌아온다.
Future<void> _comeBack(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
  await tester.pump();
}

void main() {
  tearDown(() {
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  group('위치를 확인하는 동안', () {
    testWidgets('가운데에 워드마크만 보여주고, 다음 화면은 보여주지 않는다', (tester) async {
      final locator = FakeLocator(place: _seongsu)..gate = Completer<void>();
      final places = await _pumpGate(tester, locator);

      expect(find.byType(MonoonWordmark), findsOneWidget);
      // 앱을 여는 화면과 같은 모습이라, 찾고 있다는 글이나 돌아가는 표시는 두지 않는다.
      expect(find.byType(Text), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('지도'), findsNothing);
      expect(places, isEmpty);
    });

    testWidgets('확인되면 내가 있는 곳을 알리고 다음 화면을 보여준다', (tester) async {
      final locator = FakeLocator(place: _seongsu);
      final places = await _pumpGate(tester, locator);
      await tester.pump();

      expect(places, [_seongsu]);
      expect(find.text('지도: 성수역'), findsOneWidget);
      expect(find.byType(MonoonWordmark), findsNothing);
    });
  });

  group('위치를 알 수 없을 때', () {
    testWidgets('위치 서비스가 꺼져 있으면 켜 달라고 안내하고 위치 설정을 열 수 있다', (tester) async {
      final locator = FakeLocator(problem: LocateProblem.serviceOff);
      await _pumpGate(tester, locator);
      await tester.pump();

      expect(find.text('기기의 위치 서비스가 꺼져 있어요'), findsOneWidget);
      expect(find.textContaining('지도'), findsNothing);

      await tester.tap(find.text('위치 설정 열기'));
      expect(locator.openedSettings, [LocateProblem.serviceOff]);
    });

    testWidgets('권한을 허용하지 않았으면 왜 필요한지와 칸 단위로만 쓰인다는 점을 안내한다', (tester) async {
      final locator = FakeLocator(problem: LocateProblem.permissionDenied);
      await _pumpGate(tester, locator);
      await tester.pump();

      expect(find.text('위치를 쓸 수 없어요'), findsOneWidget);
      expect(find.textContaining('칸 단위로만'), findsOneWidget);
      // 다시 물어볼 수 있으니 설정으로 보내지 않는다.
      expect(find.text('앱 설정 열기'), findsNothing);
      expect(find.text('다시 시도'), findsOneWidget);
    });

    testWidgets('권한을 다시 물을 수 없으면 앱 설정을 열 수 있다', (tester) async {
      final locator = FakeLocator(problem: LocateProblem.permissionBlocked);
      await _pumpGate(tester, locator);
      await tester.pump();

      expect(find.textContaining('설정에서 위치 권한을 허용'), findsOneWidget);

      await tester.tap(find.text('앱 설정 열기'));
      expect(locator.openedSettings, [LocateProblem.permissionBlocked]);
    });

    testWidgets('위치를 찾지 못했으면 다시 시도하라고 안내한다', (tester) async {
      final locator = FakeLocator(problem: LocateProblem.failed);
      await _pumpGate(tester, locator);
      await tester.pump();

      expect(find.text('위치를 찾지 못했어요'), findsOneWidget);
      expect(find.text('다시 시도'), findsOneWidget);
    });

    testWidgets('다시 시도해서 확인되면 다음 화면을 보여준다', (tester) async {
      final locator = FakeLocator(
        place: _seongsu,
        problem: LocateProblem.permissionDenied,
      );
      final places = await _pumpGate(tester, locator);
      await tester.pump();

      // 이번에는 권한을 허용했다.
      locator.problem = null;
      await tester.tap(find.text('다시 시도'));
      await tester.pump();
      await tester.pump();

      expect(locator.located, 2);
      expect(places, [_seongsu]);
      expect(find.text('지도: 성수역'), findsOneWidget);
    });

    testWidgets('다시 시도하는 동안에는 워드마크를 보여준다', (tester) async {
      final locator = FakeLocator(problem: LocateProblem.failed);
      await _pumpGate(tester, locator);
      await tester.pump();

      locator.gate = Completer<void>();
      await tester.tap(find.text('다시 시도'));
      await tester.pump();

      expect(find.byType(MonoonWordmark), findsOneWidget);
      expect(find.text('위치를 찾지 못했어요'), findsNothing);
    });

    testWidgets('설정에 다녀오면 저절로 다시 확인한다', (tester) async {
      final locator = FakeLocator(
        place: _seongsu,
        problem: LocateProblem.permissionBlocked,
      );
      await _pumpGate(tester, locator);
      await tester.pump();

      // 설정에서 권한을 허용하고 돌아왔다.
      locator.problem = null;
      await _comeBack(tester);

      expect(locator.located, 2);
      expect(find.text('지도: 성수역'), findsOneWidget);
    });
  });

  group('권한을 묻는 때', () {
    testWidgets('앱을 열 때와 다시 시도를 누를 때만 묻는다', (tester) async {
      final locator = FakeLocator(problem: LocateProblem.permissionDenied);
      await _pumpGate(tester, locator);
      await tester.pump();

      await tester.tap(find.text('다시 시도'));
      await tester.pump();
      await tester.pump();

      expect(locator.asked, [true, true]);
    });

    testWidgets('앱으로 돌아와서 확인할 때는 묻지 않는다', (tester) async {
      final locator = FakeLocator(problem: LocateProblem.permissionDenied);
      await _pumpGate(tester, locator);
      await tester.pump();

      await _comeBack(tester);

      expect(locator.asked, [true, false]);
    });

    testWidgets('권한을 묻는 창이 닫힐 때마다 다시 묻지 않는다', (tester) async {
      // 권한을 묻는 창이 떴다가 닫히면 앱으로 돌아온 것으로 친다.
      // 그때 또 물으면 거절할 때마다 창이 다시 떠서 끝없이 되풀이된다.
      final locator = FakeLocator(problem: LocateProblem.permissionBlocked);
      locator.onAsk = () {
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      };
      await _pumpGate(tester, locator);
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }

      expect(locator.asked.where((asked) => asked), hasLength(1));
      expect(find.text('위치를 쓸 수 없어요'), findsOneWidget);

      // 창이 닫힌 뒤에 한 번 더 앱으로 돌아와도 마찬가지다.
      await _comeBack(tester);
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }

      expect(locator.asked.where((asked) => asked), hasLength(1));
    });

    testWidgets('돌아와서 조용히 확인하는 동안에는 보이던 안내를 그대로 둔다', (tester) async {
      final locator = FakeLocator(problem: LocateProblem.permissionBlocked);
      await _pumpGate(tester, locator);
      await tester.pump();

      locator.gate = Completer<void>();
      await _comeBack(tester);

      expect(find.text('위치를 쓸 수 없어요'), findsOneWidget);
      expect(find.byType(MonoonWordmark), findsNothing);
    });

    testWidgets('돌아왔더니 이유가 달라졌으면 안내를 바꾼다', (tester) async {
      final locator = FakeLocator(problem: LocateProblem.serviceOff);
      await _pumpGate(tester, locator);
      await tester.pump();

      // 위치 서비스는 켰지만 권한은 아직 허용하지 않았다.
      locator.problem = LocateProblem.permissionDenied;
      await _comeBack(tester);

      expect(find.text('기기의 위치 서비스가 꺼져 있어요'), findsNothing);
      expect(find.text('위치를 쓸 수 없어요'), findsOneWidget);
    });
  });

  group('다른 앱에 갔다가 돌아왔을 때', () {
    testWidgets('칸이 그대로면 아무것도 바꾸지 않는다', (tester) async {
      final locator = FakeLocator(place: _seongsu);
      final places = await _pumpGate(tester, locator);
      await tester.pump();

      await _comeBack(tester);

      expect(locator.located, 2);
      expect(places, [_seongsu]);
    });

    testWidgets('칸이 바뀌었으면 새로 있는 곳을 알린다', (tester) async {
      final locator = FakeLocator(place: _seongsu);
      final places = await _pumpGate(tester, locator);
      await tester.pump();

      locator.place = _pangyo;
      await _comeBack(tester);

      expect(places, [_seongsu, _pangyo]);
      expect(find.text('지도: 삼평동'), findsOneWidget);
    });

    testWidgets('확인하는 동안에도 보고 있던 화면을 그대로 둔다', (tester) async {
      final locator = FakeLocator(place: _seongsu);
      await _pumpGate(tester, locator);
      await tester.pump();

      locator.gate = Completer<void>();
      await _comeBack(tester);

      expect(find.text('지도: 성수역'), findsOneWidget);
      expect(find.byType(MonoonWordmark), findsNothing);
    });

    testWidgets('확인에 실패해도 마지막으로 확인한 칸을 그대로 둔다', (tester) async {
      final locator = FakeLocator(place: _seongsu);
      final places = await _pumpGate(tester, locator);
      await tester.pump();

      locator.problem = LocateProblem.failed;
      await _comeBack(tester);

      expect(places, [_seongsu]);
      expect(find.text('지도: 성수역'), findsOneWidget);
      expect(find.text('위치를 찾지 못했어요'), findsNothing);
    });

    testWidgets('확인이 끝나기 전에 또 돌아와도 겹쳐서 확인하지 않는다', (tester) async {
      final locator = FakeLocator(place: _seongsu)..gate = Completer<void>();
      await _pumpGate(tester, locator);

      await _comeBack(tester);
      await _comeBack(tester);

      expect(locator.located, 1);
    });
  });
}
