import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 앱에서 쓰는 아이콘.
///
/// 선 굵기 2px로 맞춘 한 벌이다. 선택된 상태를 나타낼 때만 채운 모양(`Fill`)을 쓴다.
/// 파일은 `assets/icons/`에 있고, 출처와 고친 내용은 그 폴더의 `README.md`에 있다.
/// 새 아이콘을 넣을 때는 그 문서의 순서를 따른다.
enum MonoonIcons {
  /// 지도 탭.
  map('map'),

  /// 이웃 탭.
  group('group'),

  /// 알림 탭.
  bell('bell'),

  /// 나 탭, 사람.
  user('user'),

  /// 이웃으로 추가.
  userAdd('user_add'),

  /// 더하기.
  add('add'),

  /// 됐음, 고름.
  check('check'),

  /// 위치, 동 이름.
  pin('pin'),

  /// 위치를 알 수 없음.
  pinOff('pin_off'),

  /// 칸.
  hexagon('hexagon'),

  /// 시간, 24시간 규칙.
  time('time'),

  /// 뒤로.
  chevronLeft('chevron_left'),

  /// 닫기.
  close('close'),

  /// 더보기.
  more('more'),

  /// 검색.
  search('search'),

  /// 좋아요를 누르지 않았다.
  heart('heart'),

  /// 좋아요를 눌렀다.
  heartFill('heart_fill'),

  /// 댓글.
  chat('chat'),

  /// 보내기.
  send('send'),

  /// 영상 재생.
  playFill('play_fill'),

  /// 소리 켬.
  soundOn('sound_on'),

  /// 소리 끔.
  soundOff('sound_off'),

  /// 앞뒤 카메라 바꾸기.
  cameraSwitch('camera_switch'),

  /// 바꿀 수 없음.
  lock('lock'),

  /// 신고.
  flag('flag'),

  /// 삭제.
  trash('trash');

  const MonoonIcons(this._file);

  final String _file;

  /// 아이콘 파일의 경로.
  String get asset => 'assets/icons/$_file.svg';
}

/// [MonoonIcons]를 그린다. Material의 `Icon`과 같은 방식으로 쓴다.
///
/// [size]와 [color]를 주지 않으면 둘러싼 `IconTheme`을 따른다.
/// 그래서 `IconButton` 안에 넣으면 버튼의 색과 크기를 그대로 받는다.
class MonoonIcon extends StatelessWidget {
  const MonoonIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final MonoonIcons icon;

  /// 한 변의 길이. 주지 않으면 `IconTheme`의 크기, 그것도 없으면 24다.
  final double? size;

  /// 아이콘의 색. 주지 않으면 `IconTheme`의 색이다.
  final Color? color;

  /// 화면 낭독이 읽을 말. 꾸밈으로만 쓰는 아이콘에는 주지 않는다.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = this.size ?? theme.size ?? 24;
    final base = color ?? theme.color ?? const Color(0xFF000000);
    final opacity = theme.opacity ?? 1;
    final tint = opacity == 1 ? base : base.withValues(alpha: base.a * opacity);

    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: SvgPicture.asset(
            icon.asset,
            width: size,
            height: size,
            colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
          ),
        ),
      ),
    );
  }
}
