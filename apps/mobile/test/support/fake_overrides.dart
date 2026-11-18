import 'package:flutter_riverpod/misc.dart';
import 'package:monoon/app/di/app_overrides.dart';
import 'package:monoon/data/sample/sample_comment_repository.dart';
import 'package:monoon/data/sample/sample_like_repository.dart';
import 'package:monoon/data/sample/sample_neighbor_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/data/sample/sample_notification_repository.dart';
import 'package:monoon/data/sample/sample_place_repository.dart';
import 'package:monoon/data/sample/sample_seen_repository.dart';
import 'package:monoon/domain/repositories/comment_repository.dart';
import 'package:monoon/domain/repositories/like_repository.dart';
import 'package:monoon/domain/repositories/neighbor_repository.dart';
import 'package:monoon/domain/repositories/neighborhood_repository.dart';
import 'package:monoon/domain/repositories/notification_repository.dart';
import 'package:monoon/domain/repositories/place_locator.dart';
import 'package:monoon/domain/repositories/place_repository.dart';
import 'package:monoon/domain/repositories/seen_repository.dart';
import 'package:monoon/features/location/providers/location_providers.dart';
import 'package:monoon/features/map/providers/map_providers.dart';
import 'package:monoon/features/map/widgets/map_backdrop.dart';
import 'package:monoon/features/posting/providers/posting_providers.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';

import 'fake_locator.dart';
import 'fake_playback.dart';
import 'fake_recorder.dart';

/// 기기 장치 대신 가짜를 연결한다. `app/di/app_overrides.dart`의 테스트용 짝이다.
///
/// 주지 않은 장치와 저장소도 채워서, 테스트가 실제 카메라나 위치를 건드리지 않게 한다.
/// 저장소는 앱과 같은 예시 구현을 새로 만들어 쓴다. 테스트마다 따로라서 서로 섞이지 않는다.
List<Override> fakeOverrides({
  VideoRecorderFactory? recorderFactory,
  VideoPlaybackFactory? playbackFactory,
  PlaceLocator? locator,
  NeighborhoodRepository? neighborhood,
  LikeRepository? likes,
  SeenRepository? seen,
  CommentRepository? comments,
  NeighborRepository? neighbors,
  NotificationRepository? notifications,
  PlaceRepository? places,
}) {
  final neighborhoodRepository = neighborhood ?? SampleNeighborhoodRepository();
  final placeLocator = locator ?? FakeLocator();
  return [
    // 앱처럼, 예시 저장소에는 확인한 위치를 알려 준다.
    placeLocatorProvider.overrideWithValue(
      neighborhoodRepository is SampleNeighborhoodRepository
          ? tellingSample(placeLocator, neighborhoodRepository)
          : placeLocator,
    ),
    videoRecorderFactoryProvider.overrideWithValue(
      recorderFactory ?? FakeRecorder.new,
    ),
    recordedVideoPreviewProvider.overrideWithValue(fakeVideoPreview),
    // 테스트에는 지도 SDK가 없으니 단순한 배경을 그린다.
    mapBackdropProvider.overrideWithValue(drawnMapBackdrop),
    videoPlaybackFactoryProvider.overrideWithValue(
      playbackFactory ?? FakePlaybacks().call,
    ),
    ...useCaseOverrides(
      neighborhood: neighborhoodRepository,
      likes: likes ?? SampleLikeRepository(),
      seen: seen ?? SampleSeenRepository(),
      // 테스트가 예시 댓글에 기대지 않도록 빈 채로 시작한다.
      comments: comments ?? SampleCommentRepository(seed: false),
      // 테스트가 예시 이웃에 기대지 않도록 빈 채로 시작한다.
      neighbors: neighbors ?? SampleNeighborRepository(seed: false),
      // 테스트가 예시 알림에 기대지 않도록 빈 채로 시작한다.
      notifications: notifications ?? SampleNotificationRepository(seed: false),
      places: places ?? const SamplePlaceRepository(),
    ),
  ];
}
