import 'dart:math' as math;
import 'dart:ui';

const double _sqrt3 = 1.7320508075688772;

/// 화면에 보이는 일곱 칸의 자리. 가운데가 내 칸이고 나머지는 맞닿은 여섯 칸이다.
///
/// 육각형은 꼭짓점이 위아래를 향한다.
enum HexSlot {
  center(0, 0),
  northWest(-_sqrt3 / 2, -1.5),
  northEast(_sqrt3 / 2, -1.5),
  west(-_sqrt3, 0),
  east(_sqrt3, 0),
  southWest(-_sqrt3 / 2, 1.5),
  southEast(_sqrt3 / 2, 1.5);

  const HexSlot(this._dx, this._dy);

  final double _dx;
  final double _dy;

  /// 가운데 칸의 중심에서 이 칸의 중심까지. 반지름이 1일 때의 값이다.
  Offset get unitOffset => Offset(_dx, _dy);

  /// 화면 양옆으로 대부분 잘려 보이는 칸인지.
  bool get isSide => this == HexSlot.west || this == HexSlot.east;
}

/// 주어진 크기의 화면에 일곱 칸을 배치한다.
///
/// 줌은 고정이다. 가운데 칸의 너비가 화면 너비의 절반쯤 되게 잡는다.
class HexLayout {
  HexLayout(this.size)
    : radius = size.width * 0.29,
      center = Offset(size.width / 2, size.height * 0.5);

  final Size size;

  /// 육각형의 중심에서 꼭짓점까지의 거리.
  final double radius;

  /// 가운데 칸의 중심.
  final Offset center;

  double get cellWidth => _sqrt3 * radius;
  double get cellHeight => 2 * radius;

  Offset centerOf(HexSlot slot) => center + slot.unitOffset * radius;

  /// 칸을 감싸는 사각형. 이웃한 칸의 사각형과 모서리가 겹친다.
  Rect boundsOf(HexSlot slot) => Rect.fromCenter(
    center: centerOf(slot),
    width: cellWidth,
    height: cellHeight,
  );

  /// 화면의 한 점이 어느 칸 안에 있는지. 어느 칸에도 없으면 null이다.
  ///
  /// 사각형이 아니라 육각형 모양으로 판정한다.
  HexSlot? slotAt(Offset point) {
    for (final slot in HexSlot.values) {
      if (hexPath(centerOf(slot), radius).contains(point)) return slot;
    }
    return null;
  }
}

/// 꼭짓점이 위아래를 향한 육각형.
Path hexPath(Offset center, double radius) {
  final path = Path();
  for (var i = 0; i < 6; i++) {
    final angle = (60 * i + 30) * math.pi / 180;
    final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  return path..close();
}
