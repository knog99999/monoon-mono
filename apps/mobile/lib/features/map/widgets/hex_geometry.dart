import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

const double _sqrt3 = 1.7320508075688772;

/// 가운데 칸(내 칸)을 기준으로 한 칸의 자리.
///
/// 육각 격자의 축 좌표다. 육각형은 꼭짓점이 위아래를 향한다.
/// [q]가 1 늘면 오른쪽으로 한 칸, [r]이 1 늘면 오른쪽 아래로 한 칸 간다.
@immutable
class HexOffset {
  const HexOffset(this.q, this.r);

  final int q;
  final int r;

  static const center = HexOffset(0, 0);

  // 가운데 칸과 맞닿은 여섯 칸.
  static const northWest = HexOffset(0, -1);
  static const northEast = HexOffset(1, -1);
  static const west = HexOffset(-1, 0);
  static const east = HexOffset(1, 0);
  static const southWest = HexOffset(-1, 1);
  static const southEast = HexOffset(0, 1);

  // 바깥 칸 가운데 세로 폰 화면에 걸치는 여섯 칸.
  static const north = HexOffset(1, -2);
  static const farNorthWest = HexOffset(0, -2);
  static const farNorthEast = HexOffset(2, -2);
  static const south = HexOffset(-1, 2);
  static const farSouthWest = HexOffset(-2, 2);
  static const farSouthEast = HexOffset(0, 2);

  /// 가운데 칸에서 몇 칸 떨어져 있는지. 가운데는 0, 맞닿은 칸은 1이다.
  int get distance => (q.abs() + r.abs() + (q + r).abs()) ~/ 2;

  /// 가운데 칸의 중심에서 이 칸의 중심까지. 반지름이 1일 때의 값이다.
  Offset get unitOffset => Offset(_sqrt3 * (q + r / 2), 1.5 * r);

  /// 가운데 칸에서 [maxDistance]칸 거리 안에 있는 모든 자리.
  static List<HexOffset> disk(int maxDistance) {
    final n = maxDistance;
    return [
      for (var q = -n; q <= n; q++)
        for (var r = math.max(-n, -q - n); r <= math.min(n, -q + n); r++)
          HexOffset(q, r),
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is HexOffset && other.q == q && other.r == r;

  @override
  int get hashCode => Object.hash(q, r);

  @override
  String toString() => 'HexOffset($q, $r)';
}

/// 주어진 크기의 화면에 칸을 배치한다. 내 칸을 가운데 두고 화면을 칸으로 채운다.
///
/// 줌은 고정이다. 가운데 칸과 그 위아래 네 칸이 화면 안에 온전히 들어오는 가장 큰 크기로 잡는다.
///
/// - 가로: 위아래 줄에는 칸이 두 개씩 나란히 놓이므로 칸 너비는 화면 너비의 절반까지다.
/// - 세로: 세 줄의 전체 높이가 반지름의 다섯 배이므로 반지름은 화면 높이의 5분의 1까지다.
///
/// 세로로 긴 화면에서는 가로 제한이 걸리고, 남는 위아래 공간은 바깥 칸의 일부가 채운다.
///
/// [topInset]은 화면 위쪽에서 온전한 칸을 놓지 않을 높이다. 위쪽 바에 칸이 가려지지 않게 할 때 쓴다.
class HexLayout {
  HexLayout(this.size, {this.topInset = 0})
    : radius = math.min(
        size.width / (2 * _sqrt3),
        (size.height - topInset) / 5,
      ),
      center = Offset(size.width / 2, topInset + (size.height - topInset) / 2);

  /// 서버에서 받아 오는 범위. 내 칸에서 두 칸 거리까지다.
  static const dataDistance = 2;

  /// 칸 이름과 영상 개수가 차지하는 대략의 크기. 이름이 잘리는지 판단할 때 쓴다.
  static const _labelSize = Size(116, 36);

  /// 이름을 놓아 볼 자리. 칸의 아래쪽이 먼저이고, 아래쪽이 화면 밖이면 위쪽에 놓는다.
  static const _labelCandidates = [Alignment(0, 0.66), Alignment(0, -0.42)];

  final Size size;
  final double topInset;

  /// 육각형의 중심에서 꼭짓점까지의 거리.
  final double radius;

  /// 가운데 칸의 중심.
  final Offset center;

  double get cellWidth => _sqrt3 * radius;
  double get cellHeight => 2 * radius;

  Offset centerOf(HexOffset offset) => center + offset.unitOffset * radius;

  /// 칸을 감싸는 사각형. 이웃한 칸의 사각형과 모서리가 겹친다.
  Rect boundsOf(HexOffset offset) => Rect.fromCenter(
    center: centerOf(offset),
    width: cellWidth,
    height: cellHeight,
  );

  /// 화면에 일부라도 보이는 칸. 먼 칸부터 가까운 칸 순서라, 이 순서로 그리면 내 칸이 맨 위에 온다.
  List<HexOffset> visibleOffsets() {
    final screen = Offset.zero & size;
    final visible = HexOffset.disk(dataDistance).where((offset) {
      final shown = boundsOf(offset).intersect(screen);
      // 모서리만 스치는 칸은 보이는 것으로 치지 않는다.
      return shown.width > 1 && shown.height > 1;
    }).toList();
    return visible..sort((a, b) => b.distance.compareTo(a.distance));
  }

  /// 칸 이름과 영상 개수를 놓을 자리. 어디에 놓아도 화면에서 잘리면 null이다.
  Alignment? labelAlignmentOf(HexOffset offset) {
    final bounds = boundsOf(offset);
    for (final alignment in _labelCandidates) {
      final label = alignment.inscribe(_labelSize, bounds);
      final inside =
          label.left >= 0 &&
          label.right <= size.width &&
          label.top >= topInset &&
          label.bottom <= size.height;
      if (inside) return alignment;
    }
    return null;
  }

  /// 화면의 한 점이 어느 칸 안에 있는지. 어느 칸에도 없으면 null이다.
  ///
  /// 사각형이 아니라 육각형 모양으로 판정한다.
  HexOffset? offsetAt(Offset point) {
    for (final offset in HexOffset.disk(dataDistance)) {
      if (hexPath(centerOf(offset), radius).contains(point)) return offset;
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
