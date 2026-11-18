import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:monoon/domain/entities/hex_offset.dart';

const double _sqrt3 = 1.7320508075688772;

/// 칸의 자리를 화면 위의 거리로 바꾼다.
extension HexOffsetGeometry on HexOffset {
  /// 가운데 칸의 중심에서 이 칸의 중심까지. 반지름이 1일 때의 값이다.
  Offset get unitOffset => Offset(_sqrt3 * (q + r / 2), 1.5 * r);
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
/// [topInset]과 [bottomInset]은 화면 위쪽과 아래쪽에서 온전한 칸을 놓지 않을 높이다.
/// 떠 있는 바에 칸이 가려지지 않게 할 때 쓴다. 칸은 그 사이 영역을 기준으로 배치하고,
/// 바 뒤에는 바깥 칸의 일부가 이어진다.
class HexLayout {
  HexLayout(this.size, {this.topInset = 0, this.bottomInset = 0})
    : radius = math.min(
        size.width / (2 * _sqrt3),
        (size.height - topInset - bottomInset) / 5,
      ),
      center = Offset(
        size.width / 2,
        topInset + (size.height - topInset - bottomInset) / 2,
      );

  /// 서버에서 받아 오는 범위. 내 칸에서 두 칸 거리까지다.
  static const dataDistance = 2;

  /// 칸 이름과 영상 개수가 차지하는 대략의 크기. 이름이 잘리는지 판단할 때 쓴다.
  static const _labelSize = Size(116, 36);

  /// 이름을 놓아 볼 자리. 칸의 아래쪽이 먼저이고, 아래쪽이 화면 밖이면 위쪽에 놓는다.
  static const _labelCandidates = [Alignment(0, 0.66), Alignment(0, -0.42)];

  final Size size;
  final double topInset;
  final double bottomInset;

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
          label.bottom <= size.height - bottomInset;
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
