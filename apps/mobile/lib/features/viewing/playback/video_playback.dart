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

  /// 지금 장면에서 멈춘다. 댓글 창을 여는 동안 쓴다.
  Future<void> pause();

  /// 멈춘 곳부터 이어서 재생한다.
  Future<void> resume();

  /// 재생을 멈추고 쓰던 것을 모두 놓는다. 준비하는 도중에 불러도 된다.
  Future<void> dispose();
}

/// 영상이 있는 곳([VideoPost.source](../../../domain/entities/video_post.dart))을 받아
/// 그 영상을 재생할 장치를 만든다.
typedef VideoPlaybackFactory = VideoPlayback Function(String source);

/// `video_player`로 영상을 재생한다.
///
/// [source]의 앞부분을 보고 여는 방법을 정한다.
/// - `http:`, `https:`: 네트워크에서 받는다.
/// - `asset:`: 앱에 넣은 파일이다. 예: `asset:assets/sample_videos/a.mp4`
/// - 그 밖: 기기에 저장된 파일의 경로다.
class VideoPlayerPlayback implements VideoPlayback {
  VideoPlayerPlayback(String source) : _player = controllerFor(source);

  /// [source]를 여는 재생 장치. 테스트에서 어떤 방법으로 여는지 볼 때 쓴다.
  @visibleForTesting
  static VideoPlayerController controllerFor(String source) {
    final uri = Uri.tryParse(source);
    return switch (uri?.scheme) {
      'http' || 'https' => VideoPlayerController.networkUrl(uri!),
      'asset' => VideoPlayerController.asset(_assetKey(uri!)),
      _ => VideoPlayerController.file(File(source)),
    };
  }

  /// `asset:assets/a.mp4`와 `asset:///assets/a.mp4`를 모두 `assets/a.mp4`로 읽는다.
  static String _assetKey(Uri uri) =>
      uri.path.startsWith('/') ? uri.path.substring(1) : uri.path;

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
  Future<void> pause() async {
    if (_disposed) return;
    try {
      await _player.pause();
    } on Exception {
      // 멈추지 못하면 그대로 둔다.
    }
  }

  @override
  Future<void> resume() async {
    if (_disposed) return;
    try {
      await _player.play();
    } on Exception {
      // 이어서 재생하지 못하면 마지막으로 보이던 장면에 머문다.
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
