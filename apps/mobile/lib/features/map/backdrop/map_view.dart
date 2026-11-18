import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:monoon/domain/entities/cell_grid.dart';

/// 지도 배경이 맞춰야 할 화면. 칸을 그린 자리와 크기를 담는다.
@immutable
class MapView {
  const MapView({
    required this.cellId,
    required this.size,
    required this.cellCenter,
    required this.cellRadius,
    required this.bottomInset,
  });

  /// 가운데 칸(내 칸)의 번호.
  final String cellId;

  /// 지도를 깔 화면의 크기.
  final Size size;

  /// 화면에서 가운데 칸의 중심.
  final Offset cellCenter;

  /// 화면에서 칸 중심부터 꼭짓점까지의 거리.
  final double cellRadius;

  /// 하단 바가 가리는 높이. 지도 로고를 그 위에 둔다.
  final double bottomInset;

  /// 지도 로고를 하단 바에서 띄우는 간격.
  static const logoGap = 6.0;

  /// 지도 로고의 왼쪽 여백.
  static const logoLeft = 14.0;

  /// 지도 로고가 놓이는 자리(여유를 둔 크기). 칸과 떠오르는 글로 가리지 않는다.
  Rect get logoArea {
    final bottom = size.height - bottomInset - logoGap;
    return Rect.fromLTRB(logoLeft - 6, bottom - 26, logoLeft + 62, bottom + 4);
  }

  /// 지도 위의 칸 하나가 화면의 칸 하나와 같은 크기가 되는 줌.
  double get zoom => mapZoomFor(cellRadius);

  /// 지도의 가운데를 [cellCenter]에 두려고 지도 안쪽에 두는 여백.
  EdgeInsets get contentPadding {
    final shift = 2 * cellCenter.dy - size.height;
    return shift >= 0
        ? EdgeInsets.only(top: shift)
        : EdgeInsets.only(bottom: -shift);
  }

  @override
  bool operator ==(Object other) =>
      other is MapView &&
      other.cellId == cellId &&
      other.size == size &&
      other.cellCenter == cellCenter &&
      other.cellRadius == cellRadius &&
      other.bottomInset == bottomInset;

  @override
  int get hashCode =>
      Object.hash(cellId, size, cellCenter, cellRadius, bottomInset);
}

/// 지도 SDK의 웹 메르카토르 크기. 줌 0에서 지구 반 바퀴가 256dp다.
const double _tileSize = 256;
const double _earthRadius = 6378137;

/// 칸 반지름이 화면에서 [cellRadius]dp가 되는 지도 줌.
///
/// 칸 격자와 지도가 같은 메르카토르 좌표를 쓰므로 위도와 상관없이 정해진다.
double mapZoomFor(double cellRadius) =>
    math.log(
      cellRadius * math.pi * _earthRadius / (CellGrid.edgeMercator * _tileSize),
    ) /
    math.ln2;

/// 지도 배경을 만든다. [view]가 없으면(동네를 받아 오는 중) 단순한 배경을 그린다.
@immutable
class MapBackdropBuilder {
  const MapBackdropBuilder(this.build, {this.showsLogo = false});

  final Widget Function(BuildContext context, MapView? view) build;

  /// 지도 로고를 보여주는지. 그렇다면 칸과 떠오르는 글이 [MapView.logoArea]를 가리지 않게 한다.
  final bool showsLogo;
}
