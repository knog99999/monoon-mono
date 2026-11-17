import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';

void main() {
  final layout = HexLayout(const Size(390, 700));

  test('일곱 칸이 있고, 주변 여섯 칸은 가운데 칸에서 같은 거리에 있다', () {
    expect(HexSlot.values, hasLength(7));

    final expected = math.sqrt(3) * layout.radius;
    for (final slot in HexSlot.values.where((s) => s != HexSlot.center)) {
      final distance =
          (layout.centerOf(slot) - layout.centerOf(HexSlot.center)).distance;
      expect(distance, closeTo(expected, 0.001), reason: '$slot');
    }
  });

  test('세로로 긴 화면에서 가운데 칸의 너비는 화면 너비의 절반이다', () {
    expect(layout.cellWidth / layout.size.width, closeTo(0.5, 0.0001));
  });

  test('칸의 중심은 그 칸으로 판정된다', () {
    for (final slot in HexSlot.values) {
      expect(layout.slotAt(layout.centerOf(slot)), slot);
    }
  });

  test('가운데 칸의 사각형 모서리는 이웃 칸으로 판정된다', () {
    final center = layout.centerOf(HexSlot.center);
    final northWest = layout.centerOf(HexSlot.northWest);
    // 북서쪽 칸 안쪽이면서 가운데 칸을 감싸는 사각형에도 들어가는 점.
    final point = northWest + (center - northWest) * 0.45;

    expect(layout.boundsOf(HexSlot.center).contains(point), isTrue);
    expect(layout.slotAt(point), HexSlot.northWest);
  });

  test('칸 밖의 점은 어느 칸도 아니다', () {
    expect(layout.slotAt(const Offset(195, 2)), isNull);
  });
}
