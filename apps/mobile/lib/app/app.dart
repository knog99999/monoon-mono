import 'package:flutter/material.dart';
import 'package:monoon/app/shell/home_shell.dart';
import 'package:monoon/data/device/device_place_locator.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/designsystem/theme/app_theme.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/repositories/place_locator.dart';
import 'package:monoon/features/location/screens/location_gate.dart';
import 'package:monoon/features/map/viewmodels/neighborhood_store.dart';
import 'package:monoon/features/posting/recorder/camera_video_recorder.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/posting/widgets/recorded_video_preview.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';
import 'package:monoon/features/viewing/viewmodels/like_controller.dart';
import 'package:monoon/features/viewing/viewmodels/seen_videos.dart';

/// 앱의 최상위 위젯.
///
/// 강조 색은 사용자가 프리셋에서 고르므로, 선택이 바뀌면 테마를 다시 만든다.
class MonoonApp extends StatefulWidget {
  const MonoonApp({
    super.key,
    this.recorderFactory,
    this.previewBuilder,
    this.playbackFactory,
    this.placeLocator,
  });

  /// 영상을 찍을 장치를 만든다. 주지 않으면 기기의 카메라를 쓴다.
  /// 카메라가 없는 곳(테스트)에서 바꿔 끼운다.
  final VideoRecorderFactory? recorderFactory;

  /// 찍은 영상을 미리 보여줄 위젯. 주지 않으면 영상을 반복 재생한다.
  final RecordedVideoPreviewBuilder? previewBuilder;

  /// 영상 화면에서 영상을 재생할 장치를 만든다. 주지 않으면 기기의 재생 장치를 쓴다.
  final VideoPlaybackFactory? playbackFactory;

  /// 내가 있는 칸을 알아낸다. 주지 않으면 기기의 위치를 쓴다.
  final PlaceLocator? placeLocator;

  @override
  State<MonoonApp> createState() => _MonoonAppState();
}

class _MonoonAppState extends State<MonoonApp> {
  final _accent = ValueNotifier<AccentPreset>(AccentPreset.pink);
  final _likes = LikeController();
  final _seen = SeenVideos();
  late final PlaceLocator _locator =
      widget.placeLocator ?? DevicePlaceLocator();

  /// 지도에 보여줄 동네. 내가 있는 칸을 알고 나서 만든다.
  NeighborhoodStore? _store;

  @override
  void dispose() {
    _accent.dispose();
    _likes.dispose();
    _store?.dispose();
    super.dispose();
  }

  /// 내가 있는 칸을 가운데 둔 동네를 보여준다.
  ///
  /// 서버를 붙이기 전이라 둘레의 칸과 영상은 예시 데이터다.
  void _showPlace(MyPlace place) {
    final neighborhood = sampleNeighborhoodAt(place);
    final store = _store;
    if (store == null) {
      _store = NeighborhoodStore(neighborhood);
    } else {
      store.show(neighborhood);
    }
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
              home: LocationGate(
                locator: _locator,
                onPlaceChanged: _showPlace,
                builder: (context) => HomeShell(
                  accent: preset,
                  onAccentChanged: (next) => _accent.value = next,
                  store: _store!,
                  recorderFactory:
                      widget.recorderFactory ?? CameraVideoRecorder.new,
                  previewBuilder: widget.previewBuilder,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
