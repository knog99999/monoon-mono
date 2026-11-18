import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/cell_grid.dart';
import 'package:monoon/features/map/backdrop/map_view.dart';

/// 네이버 지도 SDK가 쓰는 식: 줌 [zoom]에서 메르카토르 1dp가 몇 미터인지.
double _mercatorMetersPerDp(double zoom) =>
    math.pi * 6378137 / (math.pow(2, zoom) * 256);

void main() {
  test('줌을 맞추면 지도 위의 칸 반지름이 화면의 칸 반지름과 같다', () {
    for (final radius in [80.0, 112.6, 150.0]) {
      final zoom = mapZoomFor(radius);
      expect(
        radius * _mercatorMetersPerDp(zoom),
        closeTo(CellGrid.edgeMercator, 1e-6),
        reason: '$radius',
      );
    }
    // 390dp 폭의 폰에서는 동네 하나가 보이는 줌이다.
    expect(mapZoomFor(112.6), closeTo(13.9, 0.05));
  });

  test('지도의 가운데를 화면의 가운데 칸 중심에 두도록 안쪽 여백을 둔다', () {
    MapView view(double centerY) => MapView(
      cellId: 'g1_0_0',
      size: const Size(390, 800),
      cellCenter: Offset(195, centerY),
      cellRadius: 112,
      bottomInset: 90,
    );

    // 칸 중심이 화면 가운데보다 아래면 위쪽에 여백을 둬서 지도의 가운데를 내린다.
    expect(view(430).contentPadding, const EdgeInsets.only(top: 60));
    // 위면 아래쪽에 여백을 둔다.
    expect(view(370).contentPadding, const EdgeInsets.only(bottom: 60));
    // 가운데면 여백이 없다.
    expect(view(400).contentPadding, EdgeInsets.zero);
  });
}
