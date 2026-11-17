import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/map/map_page.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';

/// 이름과 영상 개수를 보여주는 다섯 칸. 양옆 두 칸은 원래 잘려 보인다.
final _labeled = HexSlot.values.where((slot) => !slot.isSide);

/// 다섯 칸이 위쪽 바 아래부터 화면 끝까지의 영역 안에 온전히 들어오는지 확인한다.
void _expectLabeledCellsInside(Size screen, {double topInset = 0}) {
  final layout = HexLayout(screen, topInset: topInset);
  for (final slot in _labeled) {
    final bounds = layout.boundsOf(slot);
    expect(
      bounds.top >= topInset - 0.001 && bounds.bottom <= screen.height + 0.001,
      isTrue,
      reason: '$screen 에서 $slot 의 세로 범위 ${bounds.top}~${bounds.bottom}',
    );
    expect(
      bounds.left >= -0.001 && bounds.right <= screen.width + 0.001,
      isTrue,
      reason: '$screen 에서 $slot 의 가로 범위 ${bounds.left}~${bounds.right}',
    );
  }
}

void main() {
  test('세로 화면에서 이름을 보여주는 다섯 칸이 화면 안에 들어온다', () {
    _expectLabeledCellsInside(const Size(390, 700));
    _expectLabeledCellsInside(const Size(375, 587));
  });

  test('가로 화면에서도 이름을 보여주는 다섯 칸이 화면 안에 들어온다', () {
    _expectLabeledCellsInside(const Size(750, 300));
    _expectLabeledCellsInside(const Size(844, 330));
  });

  test('지도 화면이 쓰는 위쪽 여백을 주면 다섯 칸이 위쪽 바 아래에 놓인다', () {
    for (final screen in const [
      Size(390, 700),
      Size(375, 587),
      Size(750, 300),
      Size(844, 330),
    ]) {
      _expectLabeledCellsInside(screen, topInset: mapTopBarInset);
    }
  });

  test('세로 화면에서는 가로 제한이 걸려 칸 너비가 화면 너비의 절반이다', () {
    final layout = HexLayout(const Size(390, 700), topInset: mapTopBarInset);
    expect(layout.cellWidth, closeTo(195, 0.001));
  });

  test('가로 화면에서는 세로 제한이 걸려 세 줄의 높이가 쓸 수 있는 높이와 같다', () {
    final layout = HexLayout(const Size(750, 300), topInset: mapTopBarInset);
    expect(layout.radius * 5, closeTo(300 - mapTopBarInset, 0.001));
  });
}
