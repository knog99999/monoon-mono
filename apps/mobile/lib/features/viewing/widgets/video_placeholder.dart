import 'package:flutter/material.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/domain/entities/video_post.dart';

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
/// 예시 영상은 재생할 파일이 없어서 이 배경만 보인다. 그때는 영상 자리라는 것을
/// 알 수 있게 가운데에 재생 아이콘을 둔다.
///
/// 전체 화면에 쓰는 어두운 색만 있다. 영상 목록이 생기면 밝은 색을 더한다.
class VideoPlaceholder extends StatelessWidget {
  const VideoPlaceholder({
    super.key,
    required this.video,
    this.iconSize = 64,
    this.showIcon = true,
  });

  final VideoPost video;
  final double iconSize;

  /// 가운데에 재생 아이콘을 보여줄지. 곧 실제 영상이 덮을 자리에서는 끈다.
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final index = video.id.codeUnits.fold(0, (sum, unit) => sum + unit);
    return ColoredBox(
      color: _tints[index % _tints.length],
      child: showIcon
          ? Center(
              child: MonoonIcon(
                MonoonIcons.playFill,
                size: iconSize,
                color: const Color(0x40FFFFFF),
              ),
            )
          : const SizedBox.expand(),
    );
  }
}
