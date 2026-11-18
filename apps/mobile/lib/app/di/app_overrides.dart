import 'package:flutter_riverpod/misc.dart';
import 'package:monoon/app/env.dart';
import 'package:monoon/data/device/device_place_locator.dart';
import 'package:monoon/data/public_data/public_data_place_repository.dart';
import 'package:monoon/data/sample/sample_comment_repository.dart';
import 'package:monoon/data/sample/sample_like_repository.dart';
import 'package:monoon/data/sample/sample_neighbor_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/data/sample/sample_notification_repository.dart';
import 'package:monoon/data/sample/sample_place_repository.dart';
import 'package:monoon/data/sample/sample_reactions.dart';
import 'package:monoon/data/sample/sample_seen_repository.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/failures/locate_failure.dart';
import 'package:monoon/domain/repositories/comment_repository.dart';
import 'package:monoon/domain/repositories/like_repository.dart';
import 'package:monoon/domain/repositories/neighbor_repository.dart';
import 'package:monoon/domain/repositories/neighborhood_repository.dart';
import 'package:monoon/domain/repositories/notification_repository.dart';
import 'package:monoon/domain/repositories/place_locator.dart';
import 'package:monoon/domain/repositories/place_repository.dart';
import 'package:monoon/domain/repositories/seen_repository.dart';
import 'package:monoon/domain/usecases/comments.dart';
import 'package:monoon/domain/usecases/likes.dart';
import 'package:monoon/domain/usecases/neighborhood.dart';
import 'package:monoon/domain/usecases/neighbors.dart';
import 'package:monoon/domain/usecases/notifications.dart';
import 'package:monoon/domain/usecases/open_cell.dart';
import 'package:monoon/domain/usecases/places.dart';
import 'package:monoon/domain/usecases/seen.dart';
import 'package:monoon/features/location/providers/location_providers.dart';
import 'package:monoon/features/map/backdrop/naver_map_backdrop.dart';
import 'package:monoon/features/map/providers/map_providers.dart';
import 'package:monoon/features/map/widgets/map_backdrop.dart';
import 'package:monoon/features/notifications/providers/notification_providers.dart';
import 'package:monoon/features/posting/providers/posting_providers.dart';
import 'package:monoon/features/posting/recorder/camera_video_recorder.dart';
import 'package:monoon/features/posting/recorder/recorded_video_preview.dart';
import 'package:monoon/features/social/providers/social_providers.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';

/// 기능들이 선언한 provider에 실제 구현을 연결한다.
///
/// 기능은 무엇이 필요한지만 선언하고, 무엇을 쓸지는 여기서 정한다.
/// 규칙의 정본은 `docs/architecture/mobile.md`의 "주입"이다.
/// 테스트는 같은 provider에 가짜를 연결한다(`test/support/fake_overrides.dart`).
///
/// 서버를 붙이기 전이라 저장소는 예시 구현이다. 서버를 붙이면 여기서 바꿔 끼운다.
final List<Override> appOverrides = _sampleApp();

List<Override> _sampleApp() {
  final neighborhood = SampleNeighborhoodRepository();
  final comments = SampleCommentRepository();
  final notifications = SampleNotificationRepository();
  // 내가 영상을 올리면 예시 사용자가 좋아요와 댓글을 달고 알림을 보낸다.
  // 앱이 떠 있는 동안 계속 지켜보므로 끄지 않는다.
  SampleReactions(
    neighborhood: neighborhood,
    comments: comments,
    notifications: notifications,
  ).start();

  return [
    ...deviceOverrides(neighborhood: neighborhood),
    ...useCaseOverrides(
      neighborhood: neighborhood,
      likes: SampleLikeRepository(),
      seen: SampleSeenRepository(),
      comments: comments,
      neighbors: SampleNeighborRepository(),
      notifications: notifications,
      places: _placeRepository(),
    ),
  ];
}

/// 장소 태그의 가게를 찾는 저장소. 인증키가 있으면 공공데이터포털의 상가정보를 쓴다.
PlaceRepository _placeRepository() => Env.publicDataServiceKey.isEmpty
    ? const SamplePlaceRepository()
    : PublicDataPlaceRepository(serviceKey: Env.publicDataServiceKey);

/// 기기 장치. 테스트는 이 대신 가짜 장치를 연결한다.
List<Override> deviceOverrides({
  required SampleNeighborhoodRepository neighborhood,
}) => [
  placeLocatorProvider.overrideWith(
    (ref) => tellingSample(DevicePlaceLocator(), neighborhood),
  ),
  videoRecorderFactoryProvider.overrideWithValue(CameraVideoRecorder.new),
  recordedVideoPreviewProvider.overrideWithValue(
    (context, video) => RecordedVideoPreview(video: video),
  ),
  videoPlaybackFactoryProvider.overrideWithValue(VideoPlayerPlayback.new),
  mapBackdropProvider.overrideWithValue(
    Env.naverMapClientId.isEmpty ? drawnMapBackdrop : _naverMap.backdrop,
  ),
];

/// 네이버 지도 장치. 앱을 시작할 때 준비하고, 지도 화면에 배경으로 넘긴다.
final _naverMap = NaverMapDevice();

/// 앱을 시작하기 전에 기기 장치를 준비한다. 지도 키가 있으면 네이버 지도를 준비한다.
Future<void> prepareDevices() async {
  if (Env.naverMapClientId.isNotEmpty) {
    await _naverMap.prepare(Env.naverMapClientId);
  }
}

/// 저장소로 기능들의 유스케이스를 만든다. 앱과 테스트가 함께 쓴다.
///
/// 두 기능이 같은 저장소를 보면 각자의 유스케이스에 같은 저장소를 넘긴다.
/// 그래서 영상 화면에서 누른 좋아요가 지도에도 바로 보인다.
List<Override> useCaseOverrides({
  required NeighborhoodRepository neighborhood,
  required LikeRepository likes,
  required SeenRepository seen,
  required CommentRepository comments,
  required NeighborRepository neighbors,
  required NotificationRepository notifications,
  required PlaceRepository places,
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
  findNearbyPlacesProvider.overrideWithValue(FindNearbyPlaces(places)),
  watchCommentsProvider.overrideWithValue(WatchComments(comments)),
  addCommentProvider.overrideWithValue(AddComment(comments)),
  deleteCommentProvider.overrideWithValue(DeleteComment(comments)),
  toggleCommentLikeProvider.overrideWithValue(ToggleCommentLike(comments)),
  watchNeighborStatusProvider.overrideWithValue(WatchNeighborStatus(neighbors)),
  addNeighborProvider.overrideWithValue(AddNeighbor(neighbors)),
  removeNeighborProvider.overrideWithValue(RemoveNeighbor(neighbors)),
  openPersonProvider.overrideWithValue(OpenPerson(neighborhood)),
  socialWatchNeighborsProvider.overrideWithValue(WatchNeighbors(neighbors)),
  watchNeighborFeedProvider.overrideWithValue(
    WatchNeighborFeed(neighbors: neighbors, neighborhood: neighborhood),
  ),
  watchNotificationsProvider.overrideWithValue(
    WatchNotifications(notifications),
  ),
  watchUnreadNotificationCountProvider.overrideWithValue(
    WatchUnreadNotificationCount(notifications),
  ),
  markNotificationsReadProvider.overrideWithValue(
    MarkNotificationsRead(notifications),
  ),
];

/// 내가 있는 곳을 알아낼 때마다 예시 저장소에 알려 주는 위치 장치.
///
/// 예시 저장소는 내 둘레의 칸만 알아서, 지도를 열기 전에 칸의 영상으로 바로 들어오면
/// 내 칸을 찾지 못한다. 서버를 붙이면 칸 번호만으로 칸을 찾으므로 없앤다.
PlaceLocator tellingSample(
  PlaceLocator locator,
  SampleNeighborhoodRepository neighborhood,
) => TellingSampleLocator(locator, neighborhood);

/// [inner]가 알아낸 곳을 예시 저장소에도 알려 준다. [tellingSample]이 만든다.
class TellingSampleLocator implements PlaceLocator {
  const TellingSampleLocator(this.inner, this._neighborhood);

  /// 실제로 위치를 알아내는 장치.
  final PlaceLocator inner;
  final SampleNeighborhoodRepository _neighborhood;

  @override
  Future<MyPlace> locate({bool askPermission = true}) async {
    final place = await inner.locate(askPermission: askPermission);
    _neighborhood.remember(place);
    return place;
  }

  @override
  Future<void> openSettings(LocateProblem problem) =>
      inner.openSettings(problem);
}
