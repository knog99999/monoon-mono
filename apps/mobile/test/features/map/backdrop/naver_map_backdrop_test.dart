import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/map/backdrop/map_view.dart';
import 'package:monoon/features/map/backdrop/naver_map_backdrop.dart';
import 'package:monoon/features/map/widgets/map_backdrop.dart';

/// 화면 가운데에 칸 [cellId]를 둔 지도의 모양.
MapView _view(String cellId) => MapView(
  cellId: cellId,
  size: const Size(390, 800),
  cellCenter: const Offset(195, 400),
  cellRadius: 112,
  bottomInset: 90,
);

Future<void> _pumpBackdrop(
  WidgetTester tester,
  NaverMapDevice device,
  MapView? view,
) => tester.pumpWidget(
  MaterialApp(
    home: Builder(builder: (context) => device.backdrop.build(context, view)),
  ),
);

void main() {
  test('네이버 지도 배경은 로고를 보여준다', () {
    expect(NaverMapDevice().backdrop.showsLogo, isTrue);
  });

  testWidgets('준비하기 전에는 단순한 배경을 그린다', (tester) async {
    await _pumpBackdrop(tester, NaverMapDevice(), _view('g1_0_0'));

    expect(find.byType(MapBackdrop), findsOneWidget);
    expect(find.byType(NaverMapBackdrop), findsNothing);
  });

  testWidgets('지도를 쓸 수 있어도 격자의 칸이 아니면 단순한 배경을 그린다', (tester) async {
    await _pumpBackdrop(
      tester,
      NaverMapDevice(available: true),
      _view('sample-seongsu'),
    );

    expect(find.byType(MapBackdrop), findsOneWidget);
    expect(find.byType(NaverMapBackdrop), findsNothing);
  });

  testWidgets('지도의 모양을 아직 모르면 단순한 배경을 그린다', (tester) async {
    await _pumpBackdrop(tester, NaverMapDevice(available: true), null);

    expect(find.byType(MapBackdrop), findsOneWidget);
  });

  test('장치마다 따로 상태를 들고 있다', () {
    final ready = NaverMapDevice(available: true);
    final notReady = NaverMapDevice();

    expect(ready.available.value, isTrue);
    expect(notReady.available.value, isFalse);
  });
}
