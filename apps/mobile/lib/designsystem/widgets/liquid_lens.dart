import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// 뒤를 확대하고 가장자리에서 굴절시키는 유리 렌즈. 탭바의 고른 탭 위에 띄운다.
///
/// 굴절과 색수차는 셰이더로 그리고, 셰이더를 쓸 수 없는 곳(Impeller가 아닌 곳, 테스트)에서는
/// 가장자리의 빛과 색 띠만 그린다. 모양의 정본은 `docs/ui-design/principles.md`의 "유리 표면"이다.
class LiquidLens extends StatefulWidget {
  const LiquidLens({
    super.key,
    required this.globalOrigin,
    this.strength = 1,
    this.aberration = 1,
  });

  /// 화면에서 렌즈의 왼쪽 위. 셰이더가 렌즈의 자리를 알아야 해서 받는다.
  final Offset globalOrigin;

  /// 0이면 효과가 없고 1이면 다 들어간다. 렌즈가 나타나고 사라질 때 쓴다.
  final double strength;

  /// 색이 갈라지는 정도(논리 픽셀). 빠르게 움직일수록 키운다.
  final double aberration;

  /// 렌즈 아래를 키우는 배율.
  static const double magnify = 1.1;

  /// 가장자리에서 안쪽으로 휘는 정도(논리 픽셀).
  static const double refraction = 3.5;

  /// 굴절이 일어나는 가장자리의 폭(논리 픽셀).
  static const double edgeWidth = 16;

  static Future<ui.FragmentProgram?>? _program;

  /// 셰이더를 한 번만 읽는다. 쓸 수 없는 곳이면 null이다.
  static Future<ui.FragmentProgram?> _load() => _program ??= () async {
    if (!ui.ImageFilter.isShaderFilterSupported) return null;
    try {
      return await ui.FragmentProgram.fromAsset('shaders/liquid_lens.frag');
    } on Exception {
      return null;
    }
  }();

  @override
  State<LiquidLens> createState() => _LiquidLensState();
}

class _LiquidLensState extends State<LiquidLens> {
  ui.FragmentProgram? _program;

  @override
  void initState() {
    super.initState();
    LiquidLens._load().then((program) {
      if (mounted && program != null) setState(() => _program = program);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final radius = BorderRadius.circular(size.shortestSide / 2);
        final strength = widget.strength.clamp(0.0, 1.0);

        Widget lens = CustomPaint(
          size: size,
          painter: _LensEdgePainter(
            strength: strength,
            // 셰이더가 색을 가르지 못하면 가장자리에 색 띠를 그려 대신한다.
            fringe: _program == null ? widget.aberration * strength : 0,
          ),
        );

        final program = _program;
        if (program != null && strength > 0.01) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final shader = program.fragmentShader()
            ..setFloat(2, widget.globalOrigin.dx * dpr)
            ..setFloat(3, widget.globalOrigin.dy * dpr)
            ..setFloat(4, size.width * dpr)
            ..setFloat(5, size.height * dpr)
            ..setFloat(6, 1 + (LiquidLens.magnify - 1) * strength)
            ..setFloat(7, LiquidLens.refraction * strength * dpr)
            ..setFloat(8, widget.aberration * strength * dpr)
            ..setFloat(9, LiquidLens.edgeWidth * dpr);
          lens = BackdropFilter(
            filter: ui.ImageFilter.shader(shader),
            child: lens,
          );
        }

        return ClipRRect(borderRadius: radius, child: lens);
      },
    );
  }
}

/// 렌즈 가장자리의 빛. 위쪽이 더 밝다.
class _LensEdgePainter extends CustomPainter {
  const _LensEdgePainter({required this.strength, required this.fringe});

  final double strength;
  final double fringe;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.shortestSide / 2),
    );

    // 아주 옅은 흰 막. 렌즈가 떠 있다는 느낌을 준다.
    canvas.drawRRect(
      shape,
      Paint()..color = Colors.white.withValues(alpha: 0.10 * strength),
    );

    if (fringe > 0.2) {
      final band = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas
        ..drawRRect(
          shape.shift(Offset(fringe, 0)).deflate(1),
          band..color = const Color(0xFFFF3B6B).withValues(alpha: 0.35),
        )
        ..drawRRect(
          shape.shift(Offset(-fringe, 0)).deflate(1),
          band..color = const Color(0xFF3BA8FF).withValues(alpha: 0.35),
        );
    }

    canvas.drawRRect(
      shape.deflate(0.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.95 * strength),
            Colors.white.withValues(alpha: 0.25 * strength),
            Colors.white.withValues(alpha: 0.6 * strength),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_LensEdgePainter oldDelegate) =>
      strength != oldDelegate.strength || fringe != oldDelegate.fringe;
}
