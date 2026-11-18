import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/repositories/place_repository.dart';
import 'package:monoon/features/posting/screens/place_picker_page.dart';

import '../../../support/test_app.dart';

/// 정해 둔 장소를 돌려주거나, [fails]면 실패하는 가짜 저장소.
class _Places implements PlaceRepository {
  _Places(this.places);

  final List<PlaceTag> places;
  bool fails = false;
  int calls = 0;

  @override
  Future<List<PlaceTag>> nearby(String cellId) async {
    calls++;
    if (fails) throw const PlaceSearchException('끊김');
    return places;
  }
}

PlaceTag _store(String name, [String category = '카페']) =>
    PlaceTag(id: 'id-$name', name: name, category: category, cellId: 'near');

/// 장소 고르는 화면을 열고, 고른 장소를 [picked]에 담는다.
Future<List<PlaceTag?>> _open(WidgetTester tester, _Places places) async {
  final picked = <PlaceTag?>[];
  await pumpScreen(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async => picked.add(
              await Navigator.of(context).push<PlaceTag>(
                MaterialPageRoute(
                  builder: (_) => const PlacePickerPage(cellId: 'my-cell'),
                ),
              ),
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    ),
    places: places,
  );
  await tester.tap(find.text('열기'));
  await tester.pumpAndSettle();
  return picked;
}

void main() {
  testWidgets('둘레의 가게를 받은 순서대로 업종과 함께 보여주고, 고르면 그 가게를 가지고 닫힌다', (tester) async {
    final picked = await _open(
      tester,
      _Places([_store('가까운 카페'), _store('먼 빵집', '빵/도넛')]),
    );

    expect(
      tester.getTopLeft(find.text('가까운 카페')).dy,
      lessThan(tester.getTopLeft(find.text('먼 빵집')).dy),
    );
    expect(find.text('빵/도넛'), findsOneWidget);
    expect(find.textContaining('소상공인시장진흥공단'), findsOneWidget);

    await tester.tap(find.text('먼 빵집'));
    await tester.pumpAndSettle();

    expect(picked.single, _store('먼 빵집', '빵/도넛'));
  });

  testWidgets('이름으로 거를 수 있고, 띄어쓰기와 대소문자는 가리지 않는다', (tester) async {
    await _open(
      tester,
      _Places([_store('모퉁이 카페'), _store('Cafe Lily'), _store('골목 빵집')]),
    );

    await tester.enterText(find.byType(TextField), '모퉁이카페');
    await tester.pump();
    expect(find.text('모퉁이 카페'), findsOneWidget);
    expect(find.text('골목 빵집'), findsNothing);

    await tester.enterText(find.byType(TextField), 'cafe');
    await tester.pump();
    expect(find.text('Cafe Lily'), findsOneWidget);
    expect(find.text('모퉁이 카페'), findsNothing);
  });

  testWidgets('목록에 없는 곳은 쓴 이름 그대로 내 칸에 있는 장소로 붙인다', (tester) async {
    final picked = await _open(tester, _Places([_store('모퉁이 카페')]));

    await tester.enterText(find.byType(TextField), '  반포 한강공원 ');
    await tester.pump();
    expect(find.text('"반포 한강공원"(이)라는 가게를 찾지 못했어요.'), findsOneWidget);

    await tester.tap(find.text('"반포 한강공원" 직접 붙이기'));
    await tester.pumpAndSettle();

    final place = picked.single!;
    expect(place.isCustom, isTrue);
    expect(place.name, '반포 한강공원');
    expect(place.category, isNull);
    expect(place.cellId, 'my-cell');
  });

  testWidgets('가게를 불러오지 못해도 이름을 직접 써서 붙일 수 있고, 다시 불러올 수 있다', (tester) async {
    final places = _Places([_store('모퉁이 카페')])..fails = true;
    final picked = await _open(tester, places);

    expect(find.textContaining('불러오지 못했어요'), findsOneWidget);

    places.fails = false;
    await tester.tap(find.text('다시 불러오기'));
    await tester.pumpAndSettle();
    expect(find.text('모퉁이 카페'), findsOneWidget);
    expect(places.calls, 2);

    await tester.enterText(find.byType(TextField), '동네 놀이터');
    await tester.pump();
    await tester.tap(find.text('"동네 놀이터" 직접 붙이기'));
    await tester.pumpAndSettle();
    expect(picked.single!.name, '동네 놀이터');
  });

  testWidgets('그냥 닫으면 아무 장소도 가지지 않는다', (tester) async {
    final picked = await _open(tester, _Places([_store('모퉁이 카페')]));

    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();

    expect(picked.single, isNull);
  });
}
