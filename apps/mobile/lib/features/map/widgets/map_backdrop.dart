import 'package:flutter/material.dart';
import 'package:monoon/features/map/backdrop/map_view.dart';

/// 지도 SDK가 들어오기 전까지 쓰는 자리 표시 배경.
///
/// 밝은 지도 위에서 칸이 어떻게 보이는지 확인할 수 있도록 도로, 공원, 강을 단순하게 그린다.
/// 실제 지형과 맞지 않는다. 지도 SDK를 붙이면 이 위젯을 지도로 바꾼다.
class MapBackdrop extends StatelessWidget {
  const MapBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: ClipRect(
        child: CustomPaint(painter: _BackdropPainter(), size: Size.infinite),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  static const _land = Color(0xFFF1F2EE);
  static const _park = Color(0xFFD5E8CF);
  static const _water = Color(0xFFC3DDF3);
  static const _roadEdge = Color(0xFFDCDDD6);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = _land);

    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.12)
        ..lineTo(w * 0.36, h * 0.08)
        ..lineTo(w * 0.42, h * 0.24)
        ..lineTo(w * 0.16, h * 0.29)
        ..lineTo(0, h * 0.30)
        ..close(),
      Paint()..color = _park,
    );

    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.86)
        ..cubicTo(w * 0.3, h * 0.80, w * 0.6, h * 0.84, w, h * 0.76)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = _water,
    );

    void road(Offset from, Offset to, double width) {
      final edge = Paint()
        ..color = _roadEdge
        ..strokeWidth = width + 2
        ..strokeCap = StrokeCap.round;
      final fill = Paint()
        ..color = Colors.white
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(from, to, edge);
      canvas.drawLine(from, to, fill);
    }

    road(Offset(0, h * 0.20), Offset(w, h * 0.10), 8);
    road(Offset(0, h * 0.44), Offset(w, h * 0.33), 12);
    road(Offset(0, h * 0.68), Offset(w, h * 0.57), 8);
    road(Offset(w * 0.20, 0), Offset(w * 0.44, h * 0.84), 7);
    road(Offset(w * 0.66, 0), Offset(w * 0.92, h * 0.80), 8);
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) => false;
}

/// 지도 SDK 없이 단순한 배경을 그린다. 지도 키가 없을 때와 테스트에서 쓴다.
const drawnMapBackdrop = MapBackdropBuilder(_drawn);

Widget _drawn(BuildContext context, MapView? view) => const MapBackdrop();
