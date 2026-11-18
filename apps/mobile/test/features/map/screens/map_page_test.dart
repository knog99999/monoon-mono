import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/features/map/backdrop/map_view.dart';
import 'package:monoon/features/map/providers/map_providers.dart';
import 'package:monoon/features/map/screens/map_page.dart';
import 'package:monoon/features/map/widgets/cell_tile.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';
import 'package:monoon/features/map/widgets/logo_hole_clipper.dart';
import 'package:monoon/features/map/widgets/rising_posts.dart';
import 'package:monoon/features/viewing/screens/video_viewer_page.dart';

import '../../../support/test_app.dart';

const _screen = Size(390, 700);

Future<void> _pumpMap(WidgetTester tester, {bool reduceMotion = false}) async {
  await pumpScreen(
    tester,
    Scaffold(body: MapPage(neighborhood: sampleNeighborhood, seed: 1)),
    size: _screen,
    reduceMotion: reduceMotion,
  );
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

  testWidgets('지도 배경을 가운데 칸의 번호와 화면의 칸 중심, 크기에 맞춰 깐다', (tester) async {
    final views = <MapView?>[];
    await pumpScreen(
      tester,
      ProviderScope(
        overrides: [
          mapBackdropProvider.overrideWithValue(
            MapBackdropBuilder((context, view) {
              views.add(view);
              return const SizedBox.expand();
            }),
          ),
        ],
        child: Scaffold(
          body: MapPage(neighborhood: sampleNeighborhood, seed: 1),
        ),
      ),
      size: _screen,
    );

    final view = views.last!;
    expect(view.cellId, sampleNeighborhood.cells[HexOffset.center]!.id);
    expect(view.size, _screen);
    expect(view.cellCenter, layout.centerOf(HexOffset.center));
    expect(view.cellRadius, layout.radius);
  });

  testWidgets('가운데 칸이 없으면 지도를 맞출 곳이 없어 단순한 배경을 깐다', (tester) async {
    final views = <MapView?>[];
    await pumpScreen(
      tester,
      ProviderScope(
        overrides: [
          mapBackdropProvider.overrideWithValue(
            MapBackdropBuilder((context, view) {
              views.add(view);
              return const SizedBox.expand();
            }),
          ),
        ],
        child: const Scaffold(
          body: MapPage(
            neighborhood: Neighborhood(areaName: '빈 동네', cells: {}),
          ),
        ),
      ),
      size: _screen,
    );

    expect(views.last, isNull);
  });

  group('지도 로고', () {
    Future<void> pump(WidgetTester tester, {required bool showsLogo}) =>
        pumpScreen(
          tester,
          ProviderScope(
            overrides: [
              mapBackdropProvider.overrideWithValue(
                MapBackdropBuilder(
                  (context, view) => const SizedBox.expand(),
                  showsLogo: showsLogo,
                ),
              ),
            ],
            child: Scaffold(
              body: MapPage(neighborhood: sampleNeighborhood, seed: 1),
            ),
          ),
          size: _screen,
        );

    testWidgets('지도 로고를 보여주는 배경이면 로고 자리에는 칸도 떠오르는 글도 그리지 않는다', (tester) async {
      await pump(tester, showsLogo: true);

      final clip = tester.widget<ClipPath>(
        find.byWidgetPredicate(
          (widget) => widget is ClipPath && widget.clipper is LogoHoleClipper,
        ),
      );
      final clipper = clip.clipper! as LogoHoleClipper;
      final path = clipper.getClip(_screen);
      expect(path.contains(clipper.hole.center), isFalse);
      expect(path.contains(layout.centerOf(HexOffset.center)), isTrue);
      // 로고는 화면 왼쪽 아래에 있다.
      expect(clipper.hole.center.dx, lessThan(_screen.width / 3));
      expect(clipper.hole.center.dy, greaterThan(_screen.height / 2));
    });

    testWidgets('로고가 없는 배경이면 칸을 자르지 않는다', (tester) async {
      await pump(tester, showsLogo: false);

      expect(
        find.byWidgetPredicate(
          (widget) => widget is ClipPath && widget.clipper is LogoHoleClipper,
        ),
        findsNothing,
      );
    });
  });

  testWidgets('화면에 걸치는 열세 칸을 그리고, 화면 밖의 칸은 그리지 않는다', (tester) async {
    await _pumpMap(tester);

    expect(find.byType(CellTile), findsNWidgets(13));
    // 데이터에는 있지만 세로 폰 화면 밖에 있는 칸.
    expect(find.bySemanticsLabel(RegExp('^잠실 칸')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^금호 칸')), findsNothing);
  });

  testWidgets('일부만 보이는 바깥 칸도 누르면 그 칸의 영상이 열린다', (tester) async {
    await _pumpMap(tester);

    // 화면 맨 아래에 윗부분만 보이는 칸.
    final south = layout.centerOf(HexOffset.south);
    await tester.tapAt(Offset(south.dx, _screen.height - 20));
    await settle(tester);

    expect(find.text('압구정 칸'), findsOneWidget);
  });

  testWidgets('칸을 누르면 목록을 거치지 않고 그 칸의 영상이 바로 열린다', (tester) async {
    await _pumpMap(tester);

    await tester.tapAt(layout.centerOf(HexOffset.southEast));
    await settle(tester);

    expect(find.byType(VideoViewerPage), findsOneWidget);
    expect(find.text('한강공원 칸'), findsOneWidget);
    expect(find.text('최근 24시간 · 영상 210개'), findsOneWidget);
    // 이 칸에 가장 최근에 올린 사람의 영상부터 재생한다.
    expect(find.text('J님'), findsOneWidget);
    expect(find.text('7시 한강 러닝 같이 하실 분'), findsOneWidget);
  });

  testWidgets('칸을 다시 열면 이미 본 영상은 뒤로 가고 안 본 영상부터 나온다', (tester) async {
    await _pumpMap(tester);

    Future<void> openHangang() async {
      await tester.tapAt(layout.centerOf(HexOffset.southEast));
      await settle(tester);
    }

    Future<void> close() async {
      await tester.tap(find.byTooltip('지도로 돌아가기'));
      await settle(tester);
    }

    // 처음 열면 가장 최근에 올린 'J'의, 좋아요가 가장 많은 영상이 나온다.
    await openHangang();
    expect(find.text('7시 한강 러닝 같이 하실 분'), findsOneWidget);
    await close();

    // 다시 열면 'J'가 이 칸에 올린 영상 가운데 아직 안 본 영상이 나온다.
    await openHangang();
    expect(find.text('J님'), findsOneWidget);
    expect(find.text('러닝 끝나고 스트레칭 중'), findsOneWidget);
    await close();

    // 'J'의 영상을 다 봤으니, 이제 안 본 사람 가운데 가장 최근에 올린 '태'가 나온다.
    await openHangang();
    expect(find.text('태님'), findsOneWidget);
    expect(find.text('노을 지금 미쳤어요'), findsOneWidget);
  });

  testWidgets('누른 곳은 사각형이 아니라 육각형 모양으로 판정한다', (tester) async {
    await _pumpMap(tester);

    // 가운데 칸을 감싸는 사각형 안이지만 실제로는 북서쪽 칸에 속하는 점.
    final center = layout.centerOf(HexOffset.center);
    final northWest = layout.centerOf(HexOffset.northWest);
    await tester.tapAt(northWest + (center - northWest) * 0.45);
    await settle(tester);

    expect(find.text('서울숲 칸'), findsOneWidget);
  });

  testWidgets('시간이 지나면 칸 안에서 글이 떠오르고, 떠오르는 글은 누를 수 없다', (tester) async {
    await _pumpMap(tester);
    expect(find.byType(RisingPostChip), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));

    final chips = find.byType(RisingPostChip);
    expect(chips, findsWidgets);

    // 떠오르는 글을 눌러도 그 글이 아니라, 그 글이 있는 칸의 영상이 처음부터 열린다.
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
    await settle(tester);

    expect(find.byType(VideoViewerPage), findsOneWidget);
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
