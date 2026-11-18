import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/features/map/screens/map_page.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';

/// 가운데 칸과 그 위아래 네 칸. 어떤 화면에서도 온전히 보여야 하는 칸이다.
const _inner = [
  HexOffset.center,
  HexOffset.northWest,
  HexOffset.northEast,
  HexOffset.southWest,
  HexOffset.southEast,
];

/// 다섯 칸이 위쪽 바 아래부터 화면 끝까지의 영역 안에 온전히 들어오는지 확인한다.
void _expectInnerCellsInside(Size screen, {double topInset = 0}) {
  final layout = HexLayout(screen, topInset: topInset);
  for (final offset in _inner) {
    final bounds = layout.boundsOf(offset);
    expect(
      bounds.top >= topInset - 0.001 && bounds.bottom <= screen.height + 0.001,
      isTrue,
      reason: '$screen 에서 $offset 의 세로 범위 ${bounds.top}~${bounds.bottom}',
    );
    expect(
      bounds.left >= -0.001 && bounds.right <= screen.width + 0.001,
      isTrue,
      reason: '$screen 에서 $offset 의 가로 범위 ${bounds.left}~${bounds.right}',
    );
  }
}

/// 앱은 세로로 고정하지만, 태블릿이나 화면 분할처럼 가로로 넓은 영역에 놓여도
/// 가운데 다섯 칸이 잘리지 않아야 한다.
void main() {
  test('세로로 긴 화면에서 가운데 다섯 칸이 화면 안에 들어온다', () {
    _expectInnerCellsInside(const Size(390, 700));
    _expectInnerCellsInside(const Size(375, 587));
  });

  test('가로로 넓은 화면에서도 가운데 다섯 칸이 화면 안에 들어온다', () {
    _expectInnerCellsInside(const Size(750, 300));
    _expectInnerCellsInside(const Size(844, 330));
  });

  test('지도 화면이 쓰는 위쪽 여백을 주면 다섯 칸이 위쪽 바 아래에 놓인다', () {
    for (final screen in const [
      Size(390, 700),
      Size(375, 587),
      Size(750, 300),
      Size(844, 330),
    ]) {
      _expectInnerCellsInside(screen, topInset: mapTopBarInset);
    }
  });

  test('세로로 긴 화면에서는 가로 제한이 걸려 칸 너비가 화면 너비의 절반이다', () {
    final layout = HexLayout(const Size(390, 700), topInset: mapTopBarInset);
    expect(layout.cellWidth, closeTo(195, 0.001));
  });

  test('가로로 넓은 화면에서는 세로 제한이 걸려 세 줄의 높이가 쓸 수 있는 높이와 같다', () {
    final layout = HexLayout(const Size(750, 300), topInset: mapTopBarInset);
    expect(layout.radius * 5, closeTo(300 - mapTopBarInset, 0.001));
  });
}
