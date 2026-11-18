import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/features/map/widgets/cell_tile.dart';

import '../../../support/test_app.dart';

const _cell = MapCell(id: 'c', name: '서울숲', videoCount: 3, posts: []);

Future<CellShapePainter> _painterOf(
  WidgetTester tester, {
  required bool mine,
}) async {
  await pumpScreen(
    tester,
    Center(
      child: SizedBox(
        width: 180,
        height: 208,
        child: CellTile(
          cell: _cell,
          mine: mine,
          labelAlignment: const Alignment(0, 0.66),
          onTap: () {},
        ),
      ),
    ),
  );
  return tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<CellShapePainter>()
      .single;
}

void main() {
  testWidgets('내 칸은 바탕 없이 테두리만 그려 뒤의 지도가 그대로 보인다', (tester) async {
    final painter = await _painterOf(tester, mine: true);

    expect(painter.fillOpacity, 0);
  });

  testWidgets('다른 칸은 반투명한 흰 바탕을 깐다', (tester) async {
    final painter = await _painterOf(tester, mine: false);

    expect(painter.fillOpacity, greaterThan(0));
    expect(painter.fillOpacity, lessThan(1));
  });
}
