import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/features/map/viewmodels/map_state.dart';
import 'package:monoon/features/map/widgets/cell_style.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';

/// 떠오르는 글의 순서. 최신 글과 좋아요 많은 글을 번갈아 띄운다.
///
/// 돌려주는 목록을 처음부터 끝까지 띄우고 다시 반복한다.
/// 반복할 때를 포함해 같은 글이 연달아 나오지 않는다.
List<VideoPost> risingSequence(List<VideoPost> posts) {
  int likesOf(VideoPost post) => post.likes;
  final newestFirst = sortVideos(posts, VideoSort.newest, likesOf: likesOf);
  final byLikes = sortVideos(posts, VideoSort.popular, likesOf: likesOf);
  final sequence = <VideoPost>[];
  for (var i = 0; i < newestFirst.length; i++) {
    for (final post in [newestFirst[i], byLikes[i]]) {
      if (sequence.isEmpty || !identical(sequence.last, post)) {
        sequence.add(post);
      }
    }
  }
  if (sequence.length > 1 && identical(sequence.first, sequence.last)) {
    sequence.removeLast();
  }
  return sequence;
}

/// 칸 안에서 영상이 작은 조각으로 떠올랐다가 위에서 사라지는 효과.
///
/// 시각 효과일 뿐이라 누를 수 없고, 화면 낭독에서도 빠진다.
/// 기기에서 움직임 줄이기를 켜면 아무것도 그리지 않는다.
class RisingPosts extends StatefulWidget {
  const RisingPosts({super.key, required this.cell, this.seed});

  final MapCell cell;

  /// 떠오르는 간격과 자리를 정하는 난수의 씨앗. 테스트에서 결과를 고정할 때 쓴다.
  final int? seed;

  @override
  State<RisingPosts> createState() => _RisingPostsState();
}

class _RisingPostsState extends State<RisingPosts>
    with SingleTickerProviderStateMixin {
  /// 조각이 육각형 가장자리에서 잘리지 않도록 가운데 가까이에서만 떠오른다.
  static const _lanes = [0.43, 0.5, 0.57];

  late final Ticker _ticker;
  late final math.Random _random;
  late List<VideoPost> _sequence;

  final List<_Rising> _active = [];
  Duration _now = Duration.zero;
  Duration _nextSpawn = Duration.zero;
  int _pick = 0;
  int _lane = 0;

  @override
  void initState() {
    super.initState();
    _random = math.Random(widget.seed);
    _sequence = risingSequence(widget.cell.posts);
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _ticker.stop();
      _active.clear();
    } else if (!_ticker.isActive) {
      _now = Duration.zero;
      _nextSpawn = Duration(milliseconds: _random.nextInt(2400));
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(RisingPosts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cell != widget.cell) {
      _sequence = risingSequence(widget.cell.posts);
      _pick = 0;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// 영상이 많은 칸일수록 자주 떠오른다.
  Duration _spawnInterval() {
    final count = widget.cell.videoCount;
    final base = math.max(2500, 5800 - (math.log(count + 1) / math.ln2) * 400);
    return Duration(milliseconds: base.round() + _random.nextInt(800));
  }

  void _onTick(Duration elapsed) {
    _now = elapsed;
    final hadActive = _active.isNotEmpty;
    _active.removeWhere((rising) => elapsed >= rising.end);

    var spawned = false;
    if (elapsed >= _nextSpawn && _sequence.isNotEmpty) {
      final post = _sequence[_pick % _sequence.length];
      _pick++;
      _lane = (_lane + 1) % _lanes.length;
      _active.add(
        _Rising(
          post: post,
          lane: _lanes[_lane],
          start: elapsed,
          duration: Duration(
            milliseconds: 5600 + math.min(2400, post.likes * 60),
          ),
        ),
      );
      _nextSpawn = elapsed + _spawnInterval();
      spawned = true;
    }

    if (hadActive || spawned) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_active.isEmpty) return const SizedBox.expand();

    return IgnorePointer(
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (final rising in _active)
                  _positioned(rising, width, height),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _positioned(_Rising rising, double width, double height) {
    final progress = rising.progressAt(_now);
    final opacity = progress < 0.14
        ? progress / 0.14
        : progress > 0.62
        ? 1 - (progress - 0.62) / 0.38
        : 1.0;

    return Positioned(
      left: rising.lane * width,
      top: height * 0.54 - progress * height * 0.46,
      child: FractionalTranslation(
        translation: const Offset(-0.5, 0),
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: RisingPostChip(post: rising.post, maxWidth: width * 0.62),
        ),
      ),
    );
  }
}

class _Rising {
  _Rising({
    required this.post,
    required this.lane,
    required this.start,
    required this.duration,
  });

  final VideoPost post;

  /// 칸 너비에 대한 가로 위치. 0이 왼쪽 끝, 1이 오른쪽 끝이다.
  final double lane;
  final Duration start;
  final Duration duration;

  Duration get end => start + duration;

  double progressAt(Duration now) =>
      ((now - start).inMicroseconds / duration.inMicroseconds).clamp(0.0, 1.0);
}

/// 떠오르는 글 조각 하나. 작은 육각 썸네일과 한 줄 설명으로 이루어진다.
/// 설명이 없는 영상은 썸네일만 보여준다.
class RisingPostChip extends ConsumerWidget {
  const RisingPostChip({super.key, required this.post, required this.maxWidth});

  final VideoPost post;
  final double maxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = MonoonColors.of(context).accent;
    final border = postChipBorder(
      likes: watchMapLikes(ref).likesOf(post),
      accent: accent,
    );
    final ink = Theme.of(context).colorScheme.onSurface;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: StadiumBorder(
            side: BorderSide(color: border.color, width: border.width),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(3, 3, post.caption.isEmpty ? 3 : 10, 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _HexThumb(),
              if (post.caption.isNotEmpty) ...[
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    post.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: ink, height: 1.2),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HexThumb extends StatelessWidget {
  const _HexThumb();

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: const HexClipper(),
      child: Container(
        width: 20,
        height: 22,
        color: const Color(0xFFEEF0F2),
        alignment: Alignment.center,
        child: const MonoonIcon(
          MonoonIcons.playFill,
          size: 13,
          color: Color(0xFF666666),
        ),
      ),
    );
  }
}

/// 위젯을 육각형 모양으로 자른다. [inset]만큼 안쪽으로 줄인다.
class HexClipper extends CustomClipper<Path> {
  const HexClipper({this.inset = 0});

  final double inset;

  @override
  Path getClip(Size size) =>
      hexPath(size.center(Offset.zero), size.height / 2 - inset);

  @override
  bool shouldReclip(HexClipper oldClipper) => oldClipper.inset != inset;
}
