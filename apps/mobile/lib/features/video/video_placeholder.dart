import 'package:flutter/material.dart';

import 'model/video_post.dart';

const _tints = [
  Color(0xFF3B352C),
  Color(0xFF2B3840),
  Color(0xFF372F40),
  Color(0xFF2F3A2D),
  Color(0xFF40302F),
];

/// 영상마다 다른 색의 배경.
///
/// 영상을 불러오는 동안 전체 화면에 보여준다. 같은 영상은 항상 같은 색이다.
/// 원칙의 정본은 `docs/ui-design/principles.md`다.
///
/// 아직 영상 재생을 붙이지 않아서 지금은 이 배경만 보인다.
/// 재생을 붙이면 이 위에 영상을 올리고, 가운데 재생 아이콘은 뺀다.
///
/// 전체 화면에 쓰는 어두운 색만 있다. 영상 목록이 생기면 밝은 색을 더한다.
class VideoPlaceholder extends StatelessWidget {
  const VideoPlaceholder({super.key, required this.video, this.iconSize = 64});

  final VideoPost video;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final index = video.id.codeUnits.fold(0, (sum, unit) => sum + unit);
    return ColoredBox(
      color: _tints[index % _tints.length],
      child: Center(
        child: Icon(
          Icons.play_arrow_rounded,
          size: iconSize,
          color: const Color(0x40FFFFFF),
        ),
      ),
    );
  }
}
