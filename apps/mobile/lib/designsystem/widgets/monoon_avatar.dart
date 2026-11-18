import 'package:flutter/material.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';

/// 사람의 프로필 사진. 사진이 없으면 빈 아바타를 그린다.
class MonoonAvatar extends StatelessWidget {
  const MonoonAvatar({super.key, this.image, this.size = 28, this.ringColor});

  /// 프로필 사진. 없으면 빈 아바타다.
  final ImageProvider? image;

  /// 지름.
  final double size;

  /// 값이 있으면 둘레에 이 색의 고리를 두른다. 고른 상태를 나타낼 때 쓴다.
  final Color? ringColor;

  /// 빈 아바타의 바탕색.
  static const emptyColor = Color(0xFFD6D7DC);

  @override
  Widget build(BuildContext context) {
    final image = this.image;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: emptyColor,
        image: image == null
            ? null
            : DecorationImage(image: image, fit: BoxFit.cover),
        border: ringColor == null
            ? null
            : Border.all(
                color: ringColor!,
                width: 1.5,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
      ),
      alignment: Alignment.bottomCenter,
      child: image == null
          ? Padding(
              padding: EdgeInsets.only(top: size * 0.18),
              child: MonoonIcon(
                MonoonIcons.user,
                size: size * 0.78,
                color: Colors.white,
              ),
            )
          : null,
    );
  }
}
