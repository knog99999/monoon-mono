import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/cell/cell_page.dart';
import 'package:monoon/features/map/data/sample_neighborhood.dart';
import 'package:monoon/features/map/map_page.dart';
import 'package:monoon/features/map/widgets/cell_tile.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';
import 'package:monoon/features/map/widgets/rising_posts.dart';
import 'package:monoon/theme/accent.dart';
import 'package:monoon/theme/app_theme.dart';

const _screen = Size(390, 700);

Future<void> _pumpMap(WidgetTester tester, {bool reduceMotion = false}) async {
  tester.view.physicalSize = _screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(AccentPreset.pink),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      home: Scaffold(body: MapPage(neighborhood: sampleNeighborhood, seed: 1)),
    ),
  );
}

/// 화면 전환이 끝날 만큼 시간을 보낸다.
///
/// 지도에는 끝나지 않는 움직임이 있어서 pumpAndSettle을 쓸 수 없다.
Future<void> _settleRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  final layout = HexLayout(_screen, topInset: mapTopBarInset);

  testWidgets('동네 이름과, 이름이 잘리지 않는 일곱 칸의 이름과 영상 개수를 보여준다', (tester) async {
    await _pumpMap(tester);

    expect(find.text('성수2가'), findsOneWidget);
    expect(find.text('최근 24시간'), findsOneWidget);

    expect(find.text('성수역 · 내 칸'), findsOneWidget);
    expect(find.text('영상 86'), findsOneWidget);
    for (final name in ['서울숲', '연무장길', '뚝섬역', '한강공원']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('영상 210'), findsOneWidget);

    // 화면 위아래에 일부만 보이는 칸도 이름이 들어갈 자리가 있으면 보여준다.
    expect(find.text('왕십리'), findsOneWidget);
    expect(find.text('압구정'), findsOneWidget);

    // 옆으로 잘리는 칸은 이름을 보여주지 않는다.
    for (final name in ['응봉', '건대', '행당', '화양', '옥수', '청담']) {
      expect(find.text(name), findsNothing, reason: name);
    }
  });

  testWidgets('화면에 걸치는 열세 칸을 그리고, 화면 밖의 칸은 그리지 않는다', (tester) async {
    await _pumpMap(tester);

    expect(find.byType(CellTile), findsNWidgets(13));
    // 데이터에는 있지만 세로 폰 화면 밖에 있는 칸.
    expect(find.bySemanticsLabel(RegExp('^잠실 칸')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^금호 칸')), findsNothing);
  });

  testWidgets('일부만 보이는 바깥 칸도 누르면 그 칸의 페이지가 열린다', (tester) async {
    await _pumpMap(tester);

    // 화면 맨 아래에 윗부분만 보이는 칸.
    final south = layout.centerOf(HexOffset.south);
    await tester.tapAt(Offset(south.dx, _screen.height - 20));
    await _settleRoute(tester);

    expect(find.text('압구정 칸'), findsOneWidget);
  });

  testWidgets('칸을 누르면 그 칸의 페이지가 열린다', (tester) async {
    await _pumpMap(tester);

    await tester.tapAt(layout.centerOf(HexOffset.southEast));
    await _settleRoute(tester);

    expect(find.byType(CellPage), findsOneWidget);
    expect(find.text('한강공원 칸'), findsOneWidget);
    expect(find.text('영상 210개'), findsOneWidget);
  });

  testWidgets('누른 곳은 사각형이 아니라 육각형 모양으로 판정한다', (tester) async {
    await _pumpMap(tester);

    // 가운데 칸을 감싸는 사각형 안이지만 실제로는 북서쪽 칸에 속하는 점.
    final center = layout.centerOf(HexOffset.center);
    final northWest = layout.centerOf(HexOffset.northWest);
    await tester.tapAt(northWest + (center - northWest) * 0.45);
    await _settleRoute(tester);

    expect(find.text('서울숲 칸'), findsOneWidget);
  });

  testWidgets('시간이 지나면 칸 안에서 글이 떠오르고, 떠오르는 글은 누를 수 없다', (tester) async {
    await _pumpMap(tester);
    expect(find.byType(RisingPostChip), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));

    final chips = find.byType(RisingPostChip);
    expect(chips, findsWidgets);

    // 떠오르는 글을 눌러도 글이 아니라 그 글이 있는 칸의 페이지가 열린다.
    // 위쪽 바에 가려지거나 화면 밖에 있는 글은 누를 수 없으니 화면 안의 글을 고른다.
    final area = Rect.fromLTRB(
      0,
      mapTopBarInset,
      _screen.width,
      _screen.height,
    );
    final chipCenter = [
      for (final element in chips.evaluate())
        tester.getCenter(find.byElementPredicate((e) => e == element)),
    ].firstWhere(area.contains);
    final slot = layout.offsetAt(chipCenter)!;
    await tester.tapAt(chipCenter);
    await _settleRoute(tester);

    expect(find.byType(CellPage), findsOneWidget);
    expect(
      find.text('${sampleNeighborhood.cells[slot]!.name} 칸'),
      findsOneWidget,
    );
  });

  testWidgets('떠오르는 글은 자기 칸의 육각형 밖으로 나가지 않게 잘린다', (tester) async {
    await _pumpMap(tester);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));

    for (final chip in tester.elementList(find.byType(RisingPostChip))) {
      final clip = chip.findAncestorWidgetOfExactType<ClipPath>();
      expect(clip?.clipper, isA<HexClipper>());
    }
  });

  testWidgets('움직임 줄이기를 켜면 글이 떠오르지 않는다', (tester) async {
    await _pumpMap(tester, reduceMotion: true);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));

    expect(find.byType(RisingPostChip), findsNothing);
    expect(find.text('성수역 · 내 칸'), findsOneWidget);
  });
}
