import 'dart:math' as math;

import 'package:meta/meta.dart';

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
