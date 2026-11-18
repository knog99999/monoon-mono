import 'package:flutter_riverpod/misc.dart';
import 'package:monoon/domain/repositories/place_locator.dart';
import 'package:monoon/features/location/providers/location_providers.dart';
import 'package:monoon/features/posting/providers/posting_providers.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';

import 'fake_locator.dart';
import 'fake_playback.dart';
import 'fake_recorder.dart';

/// 기기 장치 대신 가짜를 연결한다. `app/di/app_overrides.dart`의 테스트용 짝이다.
///
/// 주지 않은 장치도 가짜로 채워서, 테스트가 실제 카메라나 위치를 건드리지 않게 한다.
List<Override> fakeOverrides({
  VideoRecorderFactory? recorderFactory,
  VideoPlaybackFactory? playbackFactory,
  PlaceLocator? locator,
}) => [
  placeLocatorProvider.overrideWithValue(locator ?? FakeLocator()),
  videoRecorderFactoryProvider.overrideWithValue(
    recorderFactory ?? FakeRecorder.new,
  ),
  recordedVideoPreviewProvider.overrideWithValue(fakeVideoPreview),
  videoPlaybackFactoryProvider.overrideWithValue(
    playbackFactory ?? FakePlaybacks().call,
  ),
];
