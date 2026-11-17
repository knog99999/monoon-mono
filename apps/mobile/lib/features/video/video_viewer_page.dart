import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/accent.dart';
import 'like_controller.dart';
import 'model/story.dart';
import 'model/video_post.dart';
import 'seen_videos.dart';
import 'video_placeholder.dart';

/// 영상을 세로 전체 화면으로 본다. 지도에서 칸을 누르면 바로 열린다.
///
/// - 위아래로 밀면 이 칸의 다른 사람 영상이 나온다.
/// - 화면의 왼쪽이나 오른쪽을 누르면 그 사람이 최근 24시간에 올린 이전, 다음 영상이 나온다.
/// - 그 사람의 영상이 여러 개면 하나가 끝날 때 다음 영상으로 이어지고, 마지막 다음에는 처음으로 돌아간다.
///   다른 사람으로는 저절로 넘어가지 않는다.
///
/// 규칙의 정본은 `docs/function-spec/viewing.md`다.
/// 댓글, 이웃 추가, 장소 태그, 신고는 PoC 다음에 넣는다.
class VideoViewerPage extends StatefulWidget {
  const VideoViewerPage({
    super.key,
    required this.cellId,
    required this.cellName,
    required this.videoCount,
    required this.stories,
    this.initialIndex = 0,
    this.now,
  });

  /// 들어온 칸. 이 칸이 아닌 곳에서 올린 영상은 동 이름까지만 보여준다.
  final String cellId;
  final String cellName;

  /// 최근 24시간 동안 이 칸에 올라온 영상 수.
  final int videoCount;

  /// 위아래로 넘겨 볼 사람별 영상 묶음. 재생할 순서대로다.
  final List<Story> stories;

  /// 처음 보여줄 묶음의 위치.
  final int initialIndex;

  /// 올린 시간을 계산할 기준 시각. 테스트에서 결과를 고정할 때 쓴다.
  final DateTime? now;

  @override
  State<VideoViewerPage> createState() => _VideoViewerPageState();
}

class _VideoViewerPageState extends State<VideoViewerPage> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );

  /// 지금 보고 있는 사람의 위치. 넘기는 도중에는 화면을 더 많이 차지한 쪽이다.
  late int _current = widget.initialIndex;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.now ?? DateTime.now();

    // 어두운 화면이라 상태바의 글자를 밝게 한다.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            if (widget.stories.isEmpty) const _EmptyCell(),
            PageView.builder(
              controller: _pages,
              scrollDirection: Axis.vertical,
              itemCount: widget.stories.length,
              onPageChanged: (index) => setState(() => _current = index),
              itemBuilder: (context, index) {
                final story = widget.stories[index];
                return _StoryPage(
                  key: ValueKey(story.authorId),
                  story: story,
                  cellId: widget.cellId,
                  now: now,
                  // 넘기는 도중에는 두 사람의 화면이 함께 보인다.
                  // 지금 보고 있는 쪽만 재생해서, 다음 사람의 영상이 미리 흘러가지 않게 한다.
                  active: index == _current,
                );
              },
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(left: 4, top: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, size: 30),
                      color: Colors.white,
                      tooltip: '지도로 돌아가기',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    IgnorePointer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${widget.cellName} 칸',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '최근 24시간 · 영상 ${widget.videoCount}개',
                            style: const TextStyle(
                              color: Color(0xA6FFFFFF),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 영상이 없는 칸에서 보여주는 안내.
class _EmptyCell extends StatelessWidget {
  const _EmptyCell();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '이 칸의 첫 영상을 올려보세요',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            Text(
              '최근 24시간 동안 올라온 영상이 여기에서 재생돼요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xA6FFFFFF), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

/// 한 사람의 영상 묶음을 보여주는 화면 한 장.
class _StoryPage extends StatefulWidget {
  const _StoryPage({
    super.key,
    required this.story,
    required this.cellId,
    required this.now,
    required this.active,
  });

  final Story story;
  final String cellId;
  final DateTime now;

  /// 지금 보고 있는 화면인지. 그럴 때만 영상을 재생한다.
  final bool active;

  @override
  State<_StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<_StoryPage>
    with SingleTickerProviderStateMixin {
  /// 영상의 재생 위치. 실제 재생을 붙이면 플레이어의 재생 위치로 바꾼다.
  ///
  /// 꾸밈용 움직임이 아니라 영상의 길이를 재는 시계다. 기기에서 움직임 줄이기를 켜면
  /// 보통의 움직임은 시간이 짧아지는데, 그러면 영상이 5초를 채우지 못하고 넘어간다.
  /// 그래서 설정과 상관없이 길이를 그대로 지키게 한다.
  late final AnimationController _playback = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_onPlaybackStatus);

  late int _index = widget.story.entryIndex;

  List<VideoPost> get _videos => widget.story.videos;
  VideoPost get _video => _videos[_index];
  bool get _hasMany => _videos.length > 1;

  @override
  void initState() {
    super.initState();
    if (widget.active) _play();
  }

  @override
  void didUpdateWidget(_StoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active == oldWidget.active) return;
    if (widget.active) {
      // 다른 사람을 보다가 넘어왔으면 처음 보여줄 영상부터 다시 재생한다.
      _index = widget.story.entryIndex;
      _play();
    } else {
      _playback.reset();
    }
  }

  @override
  void dispose() {
    _playback.dispose();
    super.dispose();
  }

  /// 지금 영상을 처음부터 재생한다. 보고 있는 화면에서만 부른다.
  void _play() {
    // 재생이 시작된 영상은 본 것으로 친다. 넘기다가 일부만 보인 영상은 재생되지 않으므로 치지 않는다.
    SeenScope.of(context).add(_video);
    _playback
      ..duration = _video.length
      ..forward(from: 0);
  }

  void _onPlaybackStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    // 영상이 끝나면 그 사람의 다음 영상으로 이어지고, 하나뿐이면 다시 재생한다.
    if (_hasMany) {
      _next();
    } else {
      _play();
    }
  }

  /// 다음 영상으로 간다. 마지막 다음에는 첫 영상으로 돌아간다.
  void _next() {
    setState(() => _index = (_index + 1) % _videos.length);
    _play();
  }

  /// 이전 영상으로 간다. 첫 영상에서는 그 영상을 처음부터 다시 재생한다.
  void _previous() {
    if (_index > 0) setState(() => _index--);
    _play();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        VideoPlaceholder(key: ValueKey(video.id), video: video),
        if (_hasMany)
          Row(
            children: [
              Expanded(
                child: _TapZone(label: '이전 영상', onTap: _previous),
              ),
              Expanded(
                child: _TapZone(label: '다음 영상', onTap: _next),
              ),
            ],
          ),
        SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 6,
                left: 14,
                right: 14,
                child: _SegmentedProgress(
                  count: _videos.length,
                  index: _index,
                  playback: _playback,
                  reduceMotion: reduceMotion,
                ),
              ),
              Positioned(
                left: 16,
                right: 76,
                bottom: 20,
                // 글자 위를 눌러도 좌우 넘기기가 되도록 누르는 동작을 통과시킨다.
                child: IgnorePointer(
                  child: _VideoInfo(
                    video: video,
                    now: widget.now,
                    elsewhere: video.cellId != widget.cellId,
                  ),
                ),
              ),
              Positioned(
                right: 8,
                bottom: 20,
                child: _LikeButton(video: video),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 화면 절반을 덮는, 눌러서 영상을 넘기는 영역.
class _TapZone extends StatelessWidget {
  const _TapZone({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _VideoInfo extends StatelessWidget {
  const _VideoInfo({
    required this.video,
    required this.now,
    required this.elsewhere,
  });

  final VideoPost video;
  final DateTime now;

  /// 들어온 칸이 아닌 곳에서 올린 영상인지. 그렇다면 동 이름까지만 보여준다.
  final bool elsewhere;

  @override
  Widget build(BuildContext context) {
    final age = formatAge(video.postedAt, now: now);

    // 올린 사람, 설명, 올린 시간을 한 번에 읽히게 묶는다.
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x33FFFFFF),
                ),
                child: ExcludeSemantics(
                  child: Text(
                    video.author.characters.first,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${video.author}님',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (video.caption.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              video.caption,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            elsewhere ? '$age · ${video.areaName}에서 올림' : age,
            style: const TextStyle(color: Color(0xA6FFFFFF), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// 좋아요 버튼. 누른 좋아요는 강조 색으로 표시한다.
class _LikeButton extends StatelessWidget {
  const _LikeButton({required this.video});

  final VideoPost video;

  @override
  Widget build(BuildContext context) {
    final likes = LikeScope.of(context);
    final liked = likes.isLiked(video);
    final color = liked ? MonoonColors.of(context).accent : Colors.white;

    // container를 주지 않으면 옆의 영상 설명과 한 덩어리로 묶여,
    // 화면 낭독에서 화면 전체가 버튼 하나로 읽힌다.
    return Semantics(
      container: true,
      button: true,
      label: liked ? '좋아요 취소' : '좋아요',
      value: '${likes.likesOf(video)}개',
      onTap: () => likes.toggle(video),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => likes.toggle(video),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                liked ? Icons.favorite : Icons.favorite_border,
                size: 30,
                color: color,
              ),
              const SizedBox(height: 2),
              Text(
                '${likes.likesOf(video)}',
                style: TextStyle(color: color, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 그 사람의 영상 수만큼 칸을 나눈 진행 막대.
///
/// 이미 본 칸은 가득 차 있고, 지금 보는 칸은 재생 위치만큼 차오르고, 남은 칸은 비어 있다.
/// 기기에서 움직임 줄이기를 켜면 지금 보는 칸을 차오르게 하지 않고 가득 찬 채로 둔다.
class _SegmentedProgress extends StatelessWidget {
  const _SegmentedProgress({
    required this.count,
    required this.index,
    required this.playback,
    required this.reduceMotion,
  });

  final int count;
  final int index;
  final Animation<double> playback;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: count > 1 ? '영상 $count개 가운데 ${index + 1}번째' : null,
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  height: 3,
                  child: ColoredBox(
                    color: const Color(0x40FFFFFF),
                    child: i < index
                        ? const ColoredBox(color: Colors.white)
                        : i > index
                        ? null
                        : reduceMotion
                        ? const ColoredBox(color: Colors.white)
                        : AnimatedBuilder(
                            animation: playback,
                            builder: (context, _) => FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: playback.value,
                              child: const ColoredBox(color: Colors.white),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
