import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/app/di/app_overrides.dart';
import 'package:monoon/data/device/device_place_locator.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/features/location/providers/location_providers.dart';
import 'package:monoon/features/map/providers/map_providers.dart';
import 'package:monoon/features/notifications/providers/notification_providers.dart';
import 'package:monoon/features/posting/providers/posting_providers.dart';
import 'package:monoon/features/social/providers/social_providers.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';

import '../../support/fake_overrides.dart';
import '../../support/test_app.dart';

/// 기능들이 선언한 장치와 유스케이스 provider. 새로 선언하면 여기에도 더한다.
final _declared = <ProviderListenable<Object?>>[
  placeLocatorProvider,
  videoRecorderFactoryProvider,
  recordedVideoPreviewProvider,
  videoPlaybackFactoryProvider,
  mapWatchNeighborhoodProvider,
  mapWatchLikesProvider,
  viewingWatchLikesProvider,
  toggleLikeProvider,
  markSeenProvider,
  openCellProvider,
  watchCommentsProvider,
  addCommentProvider,
  deleteCommentProvider,
  toggleCommentLikeProvider,
  watchNeighborStatusProvider,
  addNeighborProvider,
  removeNeighborProvider,
  openPersonProvider,
  socialWatchNeighborsProvider,
  watchNeighborFeedProvider,
  watchNotificationsProvider,
  watchUnreadNotificationCountProvider,
  markNotificationsReadProvider,
  postVideoProvider,
  findNearbyPlacesProvider,
  mapBackdropProvider,
];

void main() {
  test('앱은 기능들이 선언한 장치와 유스케이스를 모두 실제 구현에 연결한다', () {
    final container = ProviderContainer(overrides: appOverrides);
    addTearDown(container.dispose);

    for (final provider in _declared) {
      expect(
        () => container.read(provider),
        returnsNormally,
        reason: '$provider',
      );
    }
    // 기기의 위치를 쓰고, 알아낸 곳을 예시 저장소에도 알려 준다.
    expect(
      container.read(placeLocatorProvider),
      isA<TellingSampleLocator>().having(
        (locator) => locator.inner,
        'inner',
        isA<DevicePlaceLocator>(),
      ),
    );
  });

  test('지도와 영상 화면은 같은 좋아요 저장소를 본다', () async {
    final container = ProviderContainer(overrides: appOverrides);
    addTearDown(container.dispose);
    final video = testVideo('영상', likes: 3);

    final fromMap = container.read(mapWatchLikesProvider)();
    final fromViewer = container.read(viewingWatchLikesProvider)();
    final mapSeen = <MyLikes>[];
    final viewerSeen = <MyLikes>[];
    final a = fromMap.listen(mapSeen.add);
    final b = fromViewer.listen(viewerSeen.add);
    addTearDown(a.cancel);
    addTearDown(b.cancel);
    await pumpEventQueue();

    await container.read(toggleLikeProvider)(video);

    expect(mapSeen.last.likesOf(video), 4);
    expect(viewerSeen.last.likesOf(video), 4);
  });

  test('연결하지 않은 것을 쓰면 바로 실패하고 어디서 연결할지 알려준다', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    for (final provider in _declared) {
      expect(
        () => container.read(provider),
        throwsA(predicate((error) => '$error'.contains('app/di에서 연결해야 한다'))),
        reason: '$provider',
      );
    }
  });

  test('테스트용 가짜도 앱과 같은 것을 모두 바꿔 끼운다', () {
    final container = ProviderContainer(overrides: fakeOverrides());
    addTearDown(container.dispose);

    for (final provider in _declared) {
      expect(
        () => container.read(provider),
        returnsNormally,
        reason: '$provider',
      );
    }
    expect(fakeOverrides(), hasLength(appOverrides.length));
  });
}
