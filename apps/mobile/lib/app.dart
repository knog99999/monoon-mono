import 'package:flutter/material.dart';

import 'features/map/data/sample_neighborhood.dart';
import 'features/map/neighborhood_store.dart';
import 'features/post/camera_video_recorder.dart';
import 'features/post/recorded_video_preview.dart';
import 'features/post/video_recorder.dart';
import 'features/video/like_controller.dart';
import 'features/video/seen_videos.dart';
import 'features/video/video_playback.dart';
import 'shell/home_shell.dart';
import 'theme/accent.dart';
import 'theme/app_theme.dart';

/// 앱의 최상위 위젯.
///
/// 강조 색은 사용자가 프리셋에서 고르므로, 선택이 바뀌면 테마를 다시 만든다.
class MonoonApp extends StatefulWidget {
  const MonoonApp({
    super.key,
    this.recorderFactory,
    this.previewBuilder,
    this.playbackFactory,
  });

  /// 영상을 찍을 장치를 만든다. 주지 않으면 기기의 카메라를 쓴다.
  /// 카메라가 없는 곳(테스트)에서 바꿔 끼운다.
  final VideoRecorderFactory? recorderFactory;

  /// 찍은 영상을 미리 보여줄 위젯. 주지 않으면 영상을 반복 재생한다.
  final RecordedVideoPreviewBuilder? previewBuilder;

  /// 영상 화면에서 영상을 재생할 장치를 만든다. 주지 않으면 기기의 재생 장치를 쓴다.
  final VideoPlaybackFactory? playbackFactory;

  @override
  State<MonoonApp> createState() => _MonoonAppState();
}

class _MonoonAppState extends State<MonoonApp> {
  final _accent = ValueNotifier<AccentPreset>(AccentPreset.pink);
  final _likes = LikeController();
  final _seen = SeenVideos();
  final _store = NeighborhoodStore(sampleNeighborhood);

  @override
  void dispose() {
    _accent.dispose();
    _likes.dispose();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 화면이 바뀌어도 좋아요와 본 영상이 유지되도록 모든 화면의 위쪽에 둔다.
    return VideoPlaybackScope(
      factory: widget.playbackFactory ?? FileVideoPlayback.new,
      child: SeenScope(
        seen: _seen,
        child: LikeScope(
          controller: _likes,
          child: ValueListenableBuilder<AccentPreset>(
            valueListenable: _accent,
            builder: (context, preset, _) => MaterialApp(
              title: 'monoon',
              debugShowCheckedModeBanner: false,
              theme: buildAppTheme(preset),
              home: HomeShell(
                accent: preset,
                onAccentChanged: (next) => _accent.value = next,
                store: _store,
                recorderFactory:
                    widget.recorderFactory ?? CameraVideoRecorder.new,
                previewBuilder: widget.previewBuilder,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
