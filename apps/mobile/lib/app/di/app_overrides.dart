import 'package:flutter_riverpod/misc.dart';
import 'package:monoon/data/device/device_place_locator.dart';
import 'package:monoon/features/location/providers/location_providers.dart';
import 'package:monoon/features/posting/providers/posting_providers.dart';
import 'package:monoon/features/posting/recorder/camera_video_recorder.dart';
import 'package:monoon/features/posting/widgets/recorded_video_preview.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';

/// 기능들이 선언한 provider에 실제 구현을 연결한다.
///
/// 기능은 무엇이 필요한지만 선언하고, 무엇을 쓸지는 여기서 정한다.
/// 규칙의 정본은 `docs/architecture/mobile.md`의 "주입"이다.
/// 테스트는 같은 provider에 가짜를 연결한다(`test/support/fake_overrides.dart`).
final List<Override> appOverrides = [
  placeLocatorProvider.overrideWith((ref) => DevicePlaceLocator()),
  videoRecorderFactoryProvider.overrideWithValue(CameraVideoRecorder.new),
  recordedVideoPreviewProvider.overrideWithValue(
    (context, video) => RecordedVideoPreview(video: video),
  ),
  videoPlaybackFactoryProvider.overrideWithValue(FileVideoPlayback.new),
];
