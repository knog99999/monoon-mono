import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// 영상을 재생할 준비를 하지 못했다.
class VideoPlaybackException implements Exception {
  const VideoPlaybackException();
}

/// 영상 하나를 재생하는 장치.
///
/// 영상 화면은 지금 보고 있는 영상에만 이 장치를 하나 만들어 쓰고,
/// 다른 영상으로 넘기거나 화면을 닫으면 [dispose]로 끈다.
abstract class VideoPlayback {
  /// 재생할 준비를 하고 영상의 실제 길이를 돌려준다.
  ///
  /// 준비하지 못하면 [VideoPlaybackException]을 던진다.
  Future<Duration> prepare();

  /// 영상을 화면에 꽉 채워 보여주는 위젯. [prepare]가 끝난 뒤에만 부른다.
  Widget buildView(BuildContext context);

  /// 처음부터 소리와 함께 재생한다.
  Future<void> playFromStart();

  /// 재생을 멈추고 쓰던 것을 모두 놓는다. 준비하는 도중에 불러도 된다.
  Future<void> dispose();
}

/// 파일 경로를 받아 그 영상을 재생할 장치를 만든다.
typedef VideoPlaybackFactory = VideoPlayback Function(String filePath);

/// 영상 화면이 쓸 재생 장치를 정한다.
///
/// 두지 않으면 기기의 영상 재생 장치를 쓴다.
/// 영상 재생 장치가 없는 곳(테스트)에서 바꿔 끼울 때 둔다.
class VideoPlaybackScope extends InheritedWidget {
  const VideoPlaybackScope({
    super.key,
    required this.factory,
    required super.child,
  });

  final VideoPlaybackFactory factory;

  static VideoPlaybackFactory of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<VideoPlaybackScope>();
    return scope?.factory ?? FileVideoPlayback.new;
  }

  @override
  bool updateShouldNotify(VideoPlaybackScope oldWidget) =>
      factory != oldWidget.factory;
}

/// 기기에 저장된 영상 파일을 재생한다.
class FileVideoPlayback implements VideoPlayback {
  FileVideoPlayback(String filePath)
    : _player = VideoPlayerController.file(File(filePath));

  final VideoPlayerController _player;
  bool _disposed = false;

  @override
  Future<Duration> prepare() async {
    try {
      await _player.initialize();
    } on Exception {
      throw const VideoPlaybackException();
    }
    return _player.value.duration;
  }

  @override
  Widget buildView(BuildContext context) {
    final size = _player.value.size;
    if (size.isEmpty) return const SizedBox.expand();

    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: VideoPlayer(_player),
        ),
      ),
    );
  }

  @override
  Future<void> playFromStart() async {
    if (_disposed) return;
    try {
      await _player.seekTo(Duration.zero);
      if (_disposed) return;
      await _player.play();
    } on Exception {
      // 재생하지 못하면 마지막으로 보이던 장면에 머문다.
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    // 준비하는 도중이어도 재생 장치가 준비를 마친 뒤 스스로 꺼진다.
    await _player.dispose();
  }
}
