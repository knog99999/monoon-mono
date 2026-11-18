import 'dart:ui';

import 'package:flutter/material.dart';

/// 뒤의 화면이 흐리게 비치는 유리 표면. 지도 위에 떠 있는 바에 쓴다.
///
/// 기기에서 고대비를 켜면 비치지 않는 바탕과 테두리로 바꾼다.
/// 규칙의 정본은 `docs/ui-design/principles.md`의 "유리 표면"이다.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.borderRadius,
    required this.child,
  });

  /// 뒤의 화면을 흐리게 하는 정도.
  static const double blurSigma = 14;

  /// 유리 바탕의 불투명도. 낮을수록 뒤가 더 비친다.
  static const double fillOpacity = 0.5;

  final BorderRadius borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final opaque = MediaQuery.highContrastOf(context);

    return CustomPaint(
      painter: _GlassEdgePainter(borderRadius),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          enabled: !opaque,
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: opaque
                  ? scheme.surface
                  : scheme.surface.withValues(alpha: fillOpacity),
              borderRadius: borderRadius,
              border: Border.all(
                color: opaque
                    ? scheme.outline
                    : Colors.white.withValues(alpha: 0.85),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 유리의 바깥 그림자와 가는 테두리를 그린다.
///
/// 그림자를 유리 아래에 그대로 깔면 반투명한 바탕에 비쳐 유리가 탁해진다.
/// 그래서 유리 모양의 바깥에만 그린다.
class _GlassEdgePainter extends CustomPainter {
  const _GlassEdgePainter(this.borderRadius);

  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final shape = borderRadius.toRRect(bounds);
    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(bounds.inflate(64)),
      Path()..addRRect(shape),
    );

    canvas
      ..save()
      ..clipPath(outside)
      ..drawRRect(
        shape.shift(const Offset(0, 6)),
        Paint()
          ..color = const Color(0x26000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      )
      ..restore()
      ..drawRRect(
        shape.inflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x14000000),
      );
  }

  @override
  bool shouldRepaint(_GlassEdgePainter oldDelegate) =>
      borderRadius != oldDelegate.borderRadius;
}
