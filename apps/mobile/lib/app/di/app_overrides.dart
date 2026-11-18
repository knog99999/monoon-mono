import 'package:flutter_riverpod/misc.dart';
import 'package:monoon/data/device/device_place_locator.dart';
import 'package:monoon/data/sample/sample_like_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/data/sample/sample_seen_repository.dart';
import 'package:monoon/domain/repositories/like_repository.dart';
import 'package:monoon/domain/repositories/neighborhood_repository.dart';
import 'package:monoon/domain/repositories/seen_repository.dart';
import 'package:monoon/domain/usecases/likes.dart';
import 'package:monoon/domain/usecases/neighborhood.dart';
import 'package:monoon/domain/usecases/open_cell.dart';
import 'package:monoon/domain/usecases/seen.dart';
import 'package:monoon/features/location/providers/location_providers.dart';
import 'package:monoon/features/map/providers/map_providers.dart';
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
///
/// 서버를 붙이기 전이라 저장소는 예시 구현이다. 서버를 붙이면 여기서 바꿔 끼운다.
final List<Override> appOverrides = [
  ...deviceOverrides(),
  ...useCaseOverrides(
    neighborhood: SampleNeighborhoodRepository(),
    likes: SampleLikeRepository(),
    seen: SampleSeenRepository(),
  ),
];

/// 기기 장치. 테스트는 이 대신 가짜 장치를 연결한다.
List<Override> deviceOverrides() => [
  placeLocatorProvider.overrideWith((ref) => DevicePlaceLocator()),
  videoRecorderFactoryProvider.overrideWithValue(CameraVideoRecorder.new),
  recordedVideoPreviewProvider.overrideWithValue(
    (context, video) => RecordedVideoPreview(video: video),
  ),
  videoPlaybackFactoryProvider.overrideWithValue(FileVideoPlayback.new),
];

/// 저장소로 기능들의 유스케이스를 만든다. 앱과 테스트가 함께 쓴다.
///
/// 두 기능이 같은 저장소를 보면 각자의 유스케이스에 같은 저장소를 넘긴다.
/// 그래서 영상 화면에서 누른 좋아요가 지도에도 바로 보인다.
List<Override> useCaseOverrides({
  required NeighborhoodRepository neighborhood,
  required LikeRepository likes,
  required SeenRepository seen,
}) => [
  mapWatchNeighborhoodProvider.overrideWithValue(
    WatchNeighborhood(neighborhood),
  ),
  mapWatchLikesProvider.overrideWithValue(WatchMyLikes(likes)),
  viewingWatchLikesProvider.overrideWithValue(WatchMyLikes(likes)),
  toggleLikeProvider.overrideWithValue(ToggleLike(likes)),
  markSeenProvider.overrideWithValue(MarkSeen(seen)),
  openCellProvider.overrideWithValue(
    OpenCell(neighborhood: neighborhood, likes: likes, seen: seen),
  ),
  postVideoProvider.overrideWithValue(PostVideo(neighborhood)),
];
