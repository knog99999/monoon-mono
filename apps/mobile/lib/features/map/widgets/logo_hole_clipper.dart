import 'package:flutter/widgets.dart';

/// 화면 전체에서 [hole]만 비운 모양으로 자른다. 칸과 떠오르는 글이 지도 로고를 가리지 않게 한다.
class LogoHoleClipper extends CustomClipper<Path> {
  const LogoHoleClipper(this.hole);

  /// 비워 둘 자리. 지도 로고가 놓인다.
  final Rect hole;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRRect(RRect.fromRectAndRadius(hole, const Radius.circular(8)));

  @override
  bool shouldReclip(LogoHoleClipper oldClipper) => oldClipper.hole != hole;
}
