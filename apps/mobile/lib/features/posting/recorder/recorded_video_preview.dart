import 'dart:io';

import 'package:flutter/material.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:video_player/video_player.dart';

/// 방금 찍은 영상을 보여주는 위젯을 만든다.
///
/// 테스트에서는 영상 재생 장치가 없으므로 다른 위젯으로 바꿔 끼운다.
typedef RecordedVideoPreviewBuilder =
    Widget Function(BuildContext context, RecordedVideo video);

/// 방금 찍은 영상을 소리와 함께 반복 재생한다.
class RecordedVideoPreview extends StatefulWidget {
  const RecordedVideoPreview({super.key, required this.video});

  final RecordedVideo video;

  @override
  State<RecordedVideoPreview> createState() => _RecordedVideoPreviewState();
}

class _RecordedVideoPreviewState extends State<RecordedVideoPreview> {
  late final VideoPlayerController _player = VideoPlayerController.file(
    File(widget.video.path),
  );
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await _player.initialize();
      await _player.setLooping(true);
      await _player.play();
      if (mounted) setState(() => _ready = true);
    } on Exception {
      // 재생하지 못해도 올리는 데는 지장이 없으니 빈 화면으로 둔다.
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const ColoredBox(color: Color(0xFF2B3840));

    final size = _player.value.size;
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
}
