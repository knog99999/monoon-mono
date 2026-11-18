import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/core/utils/format_age.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/domain/entities/neighbor.dart';
import 'package:monoon/domain/entities/story.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';
import 'package:monoon/features/viewing/viewmodels/viewing_state.dart';
import 'package:monoon/features/viewing/widgets/comments_sheet.dart';
import 'package:monoon/features/viewing/widgets/video_placeholder.dart';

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
    this.title,
    this.subtitle,
    this.showCommentsOnOpen = false,
  });

  /// 위쪽에 보여줄 제목. 주지 않으면 칸 이름이다.
  final String? title;

  /// 제목 아래의 설명. 주지 않으면 칸의 최근 24시간 영상 수다.
  final String? subtitle;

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

  /// 참이면 처음 보여주는 영상의 댓글 창을 열어 둔다. 댓글 알림에서 들어올 때 쓴다.
  final bool showCommentsOnOpen;

  @override
  State<VideoViewerPage> createState() => _VideoViewerPageState();
}

class _VideoViewerPageState extends State<VideoViewerPage> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );

  /// 지금 보고 있는 사람의 위치. 넘기는 도중에는 화면을 더 많이 차지한 쪽이다.
  late int _current = widget.initialIndex;

  /// 아직 열지 않은, 처음에 열어 둘 댓글 창. 한 번 열면 다른 사람으로 넘겼다 돌아와도 다시 열지 않는다.
  late bool _commentsPending = widget.showCommentsOnOpen;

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
                  openCommentsOnStart:
                      _commentsPending && index == widget.initialIndex,
                  onCommentsOpened: () => _commentsPending = false,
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
                      icon: const MonoonIcon(MonoonIcons.chevronLeft, size: 30),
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
                            widget.title ?? '${widget.cellName} 칸',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            widget.subtitle ??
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
class _StoryPage extends ConsumerStatefulWidget {
  const _StoryPage({
    super.key,
    required this.story,
    required this.cellId,
    required this.now,
    required this.active,
    this.openCommentsOnStart = false,
    this.onCommentsOpened,
  });

  final Story story;
  final String cellId;
  final DateTime now;

  /// 참이면 처음 보여주는 영상의 댓글 창을 바로 연다.
  final bool openCommentsOnStart;

  /// [openCommentsOnStart]로 댓글 창을 열었을 때 부른다.
  final VoidCallback? onCommentsOpened;

  /// 지금 보고 있는 화면인지. 그럴 때만 영상을 재생한다.
  final bool active;

  @override
  ConsumerState<_StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends ConsumerState<_StoryPage>
    with SingleTickerProviderStateMixin {
  /// 영상의 재생 위치. 진행 막대를 채우고, 끝나면 다음 영상으로 넘긴다.
  ///
  /// 파일이 있는 영상은 재생 장치가 준비된 순간에 영상의 실제 길이로 맞춰 함께 시작한다.
  /// 기기에 있는 파일이라 재생이 중간에 멈칫하지 않는다고 보고 시계로 잰다.
  /// 서버에서 받아 재생하게 되면 재생 장치가 알려주는 위치로 바꿔야 한다.
  ///
  /// 꾸밈용 움직임이 아니라 영상의 길이를 재는 시계다. 기기에서 움직임 줄이기를 켜면
  /// 보통의 움직임은 시간이 짧아지는데, 그러면 영상이 5초를 채우지 못하고 넘어간다.
  /// 그래서 설정과 상관없이 길이를 그대로 지키게 한다.
  late final AnimationController _playback = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_onPlaybackStatus);

  late int _index = widget.story.entryIndex;

  /// 지금 영상의 재생 장치. 파일이 있는 영상을 보고 있을 때만 있다.
  VideoPlayback? _player;

  /// [_player]가 준비를 마쳐 화면에 보여줄 수 있는지.
  bool _playerReady = false;

  /// [_player]가 재생하는 영상.
  String? _playerVideoId;

  /// [_player]가 알려준 영상의 실제 길이.
  Duration _playerLength = Duration.zero;

  /// 재생을 새로 시작할 때마다 늘린다. 준비를 기다리는 사이에 다른 영상으로
  /// 넘어갔는지 알아내는 데 쓴다.
  int _request = 0;

  /// 댓글 창이나 묻는 창이 영상을 가리고 있는지. 가리는 동안에는 영상과 시계가 멈춰 있다.
  bool _held = false;

  /// 지금 영상의 길이를 알아 시계를 돌릴 수 있는지. 영상을 준비하는 동안에는 거짓이다.
  bool _clockReady = false;

  /// 창이 떠 있는 동안 영상 준비가 끝나, 창을 닫으면 처음부터 재생해야 하는지.
  bool _startOnRelease = false;

  List<VideoPost> get _videos => widget.story.videos;
  VideoPost get _video => _videos[_index];
  bool get _hasMany => _videos.length > 1;

  @override
  void initState() {
    super.initState();
    final openComments = widget.active && widget.openCommentsOnStart;
    // 댓글 창은 화면이 그려진 뒤에 열린다. 그 전에 영상이 흘러가지 않게 처음부터 멈춰 둔다.
    if (openComments) _held = true;
    if (widget.active) _play();
    if (openComments) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onCommentsOpened?.call();
        unawaited(_openComments());
      });
    }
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
      _stop();
    }
  }

  @override
  void dispose() {
    _request++;
    _releasePlayer();
    _playback.dispose();
    super.dispose();
  }

  /// 지금 영상을 처음부터 재생한다. 보고 있는 화면에서만 부른다.
  void _play() {
    final video = _video;
    final request = ++_request;
    final filePath = video.filePath;

    // 파일이 없는 영상은 색 배경만 보여주고 영상 길이만큼 시간을 보낸다.
    if (filePath == null) {
      _releasePlayer();
      _startClock(video.length);
      return;
    }

    // 같은 영상을 다시 재생할 때는 준비된 재생 장치를 그대로 쓴다.
    final player = _player;
    if (player != null && _playerReady && _playerVideoId == video.id) {
      _startClock(_playerLength, startPlayer: true);
      return;
    }

    _releasePlayer();
    // 영상이 준비될 때까지 진행 막대를 비워 두고, 시계도 돌리지 않는다.
    _resetClock();
    unawaited(_prepare(video, filePath, request));
  }

  /// 재생 장치를 준비하고, 준비되면 영상과 시계를 함께 시작한다.
  Future<void> _prepare(VideoPost video, String filePath, int request) async {
    final player = ref.read(videoPlaybackFactoryProvider)(filePath);
    _player = player;
    _playerVideoId = video.id;

    Duration? length;
    try {
      length = await player.prepare();
    } on VideoPlaybackException {
      length = null;
    }

    // 기다리는 사이에 다른 영상으로 넘어갔거나 화면이 닫혔다.
    // 그때 이 재생 장치는 이미 껐으므로 여기서는 아무것도 하지 않는다.
    if (!mounted || request != _request) return;

    if (length == null) {
      // 불러오지 못했으면 색 배경을 그대로 두고 영상 길이만큼 시간을 보낸다.
      _releasePlayer();
      _startClock(video.length);
      return;
    }

    // 길이를 알 수 없는 영상은 올릴 때 잰 길이를 쓴다.
    final playerLength = length > Duration.zero ? length : video.length;
    setState(() {
      _playerReady = true;
      _playerLength = playerLength;
    });
    _startClock(_playerLength, startPlayer: true);
  }

  /// 재생 위치를 재는 시계를 처음부터 돌린다. [startPlayer]면 재생 장치도 처음부터 재생한다.
  void _startClock(Duration length, {bool startPlayer = false}) {
    // 재생이 시작된 영상은 본 것으로 친다. 넘기다가 일부만 보인 영상은 재생되지 않으므로 치지 않는다.
    ref.read(markSeenProvider)(_video);
    _playback.duration = length;
    _clockReady = true;
    // 창을 연 사이에 영상 준비가 끝났으면, 창을 닫을 때까지 처음 장면에서 기다린다.
    // 재생 장치는 아예 시작하지 않는다. 시작한 뒤에 멈추면, 처음 장면으로 옮기기를
    // 기다리던 재생이 멈춘 뒤에 시작될 수 있다.
    if (_held) {
      _playback.value = 0;
      _startOnRelease = startPlayer;
      return;
    }
    if (startPlayer) unawaited(_player?.playFromStart());
    _playback.forward(from: 0);
  }

  /// 시계를 비우고, 다음 영상의 길이를 알 때까지 돌리지 않는다.
  void _resetClock() {
    _clockReady = false;
    _startOnRelease = false;
    _playback.reset();
  }

  /// [show]로 띄운 창이 떠 있는 동안 영상과 시계를 멈추고, 닫히면 멈춘 곳부터 이어서 재생한다.
  ///
  /// 멈추지 않으면 그 사람의 다음 영상으로 넘어가서, 창에서 보던 영상과 뒤의 영상이 어긋난다.
  Future<T> _hold<T>(Future<T> Function() show) async {
    _held = true;
    _playback.stop();
    unawaited(_player?.pause());
    try {
      return await show();
    } finally {
      _held = false;
      _release();
    }
  }

  /// 창이 닫히면 멈춘 곳부터, 창이 떠 있는 동안 준비가 끝난 영상은 처음부터 재생한다.
  void _release() {
    if (!mounted || !widget.active) return;
    // 아직 준비 중인 영상은 준비가 끝날 때 시작하므로 여기서는 그대로 둔다.
    if (!_clockReady) return;
    if (_startOnRelease) {
      _startOnRelease = false;
      unawaited(_player?.playFromStart());
      _playback.forward(from: 0);
    } else if (_playback.value < 1) {
      _playback.forward();
      unawaited(_player?.resume());
    }
  }

  /// 지금 영상의 댓글 창을 연다.
  Future<void> _openComments() {
    final video = _video;
    return _hold(() => showCommentsSheet(context, video: video));
  }

  /// 재생을 멈춘다. 다른 사람으로 넘어가 이 화면을 보고 있지 않을 때 부른다.
  void _stop() {
    _request++;
    _releasePlayer();
    _resetClock();
  }

  /// 쓰던 재생 장치를 끈다. 준비하는 도중이어도 끈다.
  void _releasePlayer() {
    final player = _player;
    if (player == null) return;
    _player = null;
    _playerReady = false;
    _playerVideoId = null;
    unawaited(player.dispose());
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
    final player = _playerReady && _playerVideoId == video.id ? _player : null;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 영상을 불러오는 동안, 그리고 파일이 없는 영상에서 보이는 배경.
        VideoPlaceholder(
          key: ValueKey(video.id),
          video: video,
          showIcon: video.filePath == null,
        ),
        if (player != null)
          KeyedSubtree(
            key: ValueKey('playback-${video.id}'),
            child: player.buildView(context),
          ),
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _NeighborButton(video: video, hold: _hold),
                    const SizedBox(height: 10),
                    _LikeButton(video: video),
                    const SizedBox(height: 6),
                    _CommentButton(video: video, onTap: _openComments),
                  ],
                ),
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
          if (video.place case final place?) ...[
            const SizedBox(height: 8),
            // 장소를 누르면 그 장소의 칸으로 지도를 옮기는 기능은 네이버 지도를 붙일 때 만든다.
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MonoonIcon(
                  MonoonIcons.pin,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    place.name,
                    semanticsLabel: '장소 ${place.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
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
class _LikeButton extends ConsumerWidget {
  const _LikeButton({required this.video});

  final VideoPost video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final likes = ref.watch(viewingLikesProvider).value ?? const MyLikes();
    void toggle() => ref.read(toggleLikeProvider)(video);
    final liked = likes.isLiked(video);
    final color = liked ? MonoonColors.of(context).accent : Colors.white;

    // container를 주지 않으면 옆의 영상 설명과 한 덩어리로 묶여,
    // 화면 낭독에서 화면 전체가 버튼 하나로 읽힌다.
    return Semantics(
      container: true,
      button: true,
      label: liked ? '좋아요 취소' : '좋아요',
      value: '${likes.likesOf(video)}개',
      onTap: toggle,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MonoonIcon(
                liked ? MonoonIcons.heartFill : MonoonIcons.heart,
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

/// 영상을 올린 사람의 아바타와 이웃 버튼. 내 영상에는 보이지 않는다.
///
/// 처음 이웃으로 추가할 때는 내 지난 위치가 그 사람에게 보인다는 점을 안내하고 한 번 더 묻는다.
/// 규칙의 정본은 `docs/function-spec/social.md`의 "이웃"이다.
class _NeighborButton extends ConsumerWidget {
  const _NeighborButton({required this.video, required this.hold});

  final VideoPost video;

  /// 묻는 창이 떠 있는 동안 영상을 멈춰 둔다.
  final Future<T> Function<T>(Future<T> Function() show) hold;

  Future<void> _onTap(
    BuildContext context,
    WidgetRef ref,
    NeighborStatus status,
  ) async {
    if (status == NeighborStatus.none) {
      if (!ref.read(neighborNoticeShownProvider)) {
        final confirmed = await _ask(
          context,
          title: '${video.author}님을 이웃으로 추가할까요?',
          message:
              '${video.author}님의 영상이 이웃 탭에 모여요.\n'
              '그리고 내가 지난 영상을 올린 칸의 위치가 ${video.author}님에게 보여요.',
          confirm: '추가',
        );
        if (confirmed != true) return;
        ref.read(neighborNoticeShownProvider.notifier).markShown();
      }
      await ref.read(addNeighborProvider)(video);
      return;
    }

    final confirmed = await _ask(
      context,
      title: '${video.author}님을 이웃에서 뺄까요?',
      message: '내 지난 영상을 올린 칸의 위치가 ${video.author}님에게 더 이상 보이지 않아요.',
      confirm: '빼기',
    );
    if (confirmed == true) {
      await ref.read(removeNeighborProvider)(video.authorId);
    }
  }

  Future<bool?> _ask(
    BuildContext context, {
    required String title,
    required String message,
    required String confirm,
  }) => hold(
    () => showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirm),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(neighborStatusProvider(video.authorId)).value;
    if (status == null || status == NeighborStatus.me) {
      return const SizedBox.shrink();
    }

    final added = status != NeighborStatus.none;
    final label = switch (status) {
      NeighborStatus.mutual => '서로이웃',
      NeighborStatus.neighbor => '이웃',
      _ => '이웃 추가',
    };

    return Semantics(
      container: true,
      button: true,
      label: added
          ? '$label, ${video.author}님 이웃에서 빼기'
          : '${video.author}님 이웃 추가',
      onTap: () => _onTap(context, ref, status),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onTap(context, ref, status),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 44,
                height: 48,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x33FFFFFF),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        video.author.characters.first,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      child: Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: added ? Colors.white : Colors.black,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: MonoonIcon(
                          added ? MonoonIcons.check : MonoonIcons.add,
                          size: 14,
                          color: added ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 댓글 버튼. 아래에 그 영상의 댓글 수를 보여준다.
class _CommentButton extends ConsumerWidget {
  const _CommentButton({required this.video, required this.onTap});

  final VideoPost video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(commentsProvider(video.id)).value?.length ?? 0;

    return Semantics(
      container: true,
      button: true,
      label: '댓글',
      value: '$count개',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MonoonIcon(MonoonIcons.chat, size: 30, color: Colors.white),
              const SizedBox(height: 2),
              Text(
                '$count',
                style: const TextStyle(color: Colors.white, fontSize: 12),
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
