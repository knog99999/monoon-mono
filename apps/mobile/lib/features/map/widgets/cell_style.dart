import 'dart:math' as math;
import 'dart:ui';

/// 이 값 이상이면 핫한 칸으로 보고 물결을 낸다.
const int hotHeat = 30;

/// 칸 테두리의 색과 굵기.
class CellBorder {
  const CellBorder({required this.color, required this.width});

  final Color color;
  final double width;
}

/// 칸의 테두리를 정한다.
///
/// 좋아요가 많은 칸일수록 강조 색 테두리가 진하고 두껍다.
/// 내 칸은 강조 색이 아니라 검은 테두리로 구분한다.
CellBorder cellBorder({
  required int heat,
  required bool mine,
  required Color accent,
  required Color ink,
}) {
  if (mine) return CellBorder(color: ink, width: 2.6);
  final alpha = 0.30 + math.min(0.70, heat * 0.02);
  final width = 1.8 + math.min(4.2, heat / 9);
  return CellBorder(
    color: accent.withValues(alpha: alpha),
    width: width,
  );
}

/// 떠오르는 글 조각의 테두리. 좋아요가 많은 글일수록 진하고 두껍다.
CellBorder postChipBorder({required int likes, required Color accent}) {
  final alpha = 0.35 + math.min(0.65, likes * 0.02);
  final width = likes >= hotHeat
      ? 2.5
      : likes >= 10
      ? 2.0
      : 1.5;
  return CellBorder(
    color: accent.withValues(alpha: alpha),
    width: width,
  );
}
