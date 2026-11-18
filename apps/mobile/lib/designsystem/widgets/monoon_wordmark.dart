import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 모눈 워드마크. 글자색으로 칠해 그린다.
///
/// 쓰는 곳은 `docs/ui-design/principles.md`의 "로고"에 있다.
class MonoonWordmark extends StatelessWidget {
  const MonoonWordmark({super.key, this.height = 28, this.color});

  /// 워드마크의 높이. 폭은 원본 비율을 따른다.
  final double height;

  /// 칠할 색. 주지 않으면 화면의 글자색이다.
  final Color? color;

  /// 원본의 폭 대 높이.
  static const aspectRatio = 3216 / 632;

  static const asset = 'assets/brand/wordmark.svg';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '모눈',
      image: true,
      child: SvgPicture.asset(
        asset,
        height: height,
        width: height * aspectRatio,
        excludeFromSemantics: true,
        colorFilter: ColorFilter.mode(
          color ?? Theme.of(context).colorScheme.onSurface,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}
