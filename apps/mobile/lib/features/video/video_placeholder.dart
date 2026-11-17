import 'package:flutter/material.dart';

import 'model/video_post.dart';

const _lightTints = [
  Color(0xFFE9E4DC),
  Color(0xFFDFE6EA),
  Color(0xFFE6E0EA),
  Color(0xFFE2E9DF),
  Color(0xFFEADFDF),
];

const _darkTints = [
  Color(0xFF3B352C),
  Color(0xFF2B3840),
  Color(0xFF372F40),
  Color(0xFF2F3A2D),
  Color(0xFF40302F),
];

/// 영상마다 다른 색의 배경.
///
/// 영상을 불러오는 동안 썸네일과 전체 화면에 보여준다. 같은 영상은 항상 같은 색이다.
/// 원칙의 정본은 `docs/ui-design/principles.md`다.
///
/// 아직 영상 재생을 붙이지 않아서 지금은 이 배경만 보인다.
/// 재생을 붙이면 이 위에 영상을 올리고, 가운데 재생 아이콘은 뺀다.
class VideoPlaceholder extends StatelessWidget {
  const VideoPlaceholder({
    super.key,
    required this.video,
    required this.dark,
    this.iconSize = 28,
  });

  final VideoPost video;

  /// 전체 화면 재생에서는 어두운 색, 목록의 썸네일에서는 밝은 색을 쓴다.
  final bool dark;

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final tints = dark ? _darkTints : _lightTints;
    final index = video.id.codeUnits.fold(0, (sum, unit) => sum + unit);
    return ColoredBox(
      color: tints[index % tints.length],
      child: Center(
        child: Icon(
          Icons.play_arrow_rounded,
          size: iconSize,
          color: dark ? const Color(0x40FFFFFF) : const Color(0x47000000),
        ),
      ),
    );
  }
}
