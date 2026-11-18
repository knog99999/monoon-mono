import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/app/router/app_router.dart';
import 'package:monoon/data/sample/sample_comment_repository.dart';
import 'package:monoon/data/sample/sample_like_repository.dart';
import 'package:monoon/data/sample/sample_neighbor_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/data/sample/sample_notification_repository.dart';
import 'package:monoon/data/sample/sample_seen_repository.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/designsystem/theme/app_theme.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/domain/repositories/place_repository.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';

import 'fake_overrides.dart';

/// 테스트에서 시각을 고정할 때 쓰는 기준 시각.
final testNow = DateTime(2026, 11, 17, 18);

var _nextId = 0;

/// 테스트용 영상이 기본으로 속하는 칸.
const testCellId = 'cell';

/// [minutesAgo]분 전에 올라온 테스트용 영상.
///
/// 닉네임이 같으면 같은 사람으로 본다.
VideoPost testVideo(
  String caption, {
  int likes = 0,
  String author = '가',
  int minutesAgo = 10,
  String cellId = testCellId,
  String areaName = '성수1가',
  Duration length = const Duration(seconds: 5),
  String? filePath,
  String? videoUrl,
}) => VideoPost(
  id: 'test-video-${_nextId++}',
  authorId: 'user-$author',
  author: author,
  caption: caption,
  postedAt: testNow.subtract(Duration(minutes: minutesAgo)),
  likes: likes,
  cellId: cellId,
  areaName: areaName,
  length: length,
  filePath: filePath,
  videoUrl: videoUrl,
);

/// 화면 하나를 앱과 같은 테마와 저장소 아래에 띄운다. 돌려주는 값은 좋아요 저장소다.
///
/// 폰 크기의 세로 화면으로 맞춘다.
Future<SampleLikeRepository> pumpScreen(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(390, 700),
  bool reduceMotion = false,
  SampleLikeRepository? likes,
  SampleSeenRepository? seen,
  SampleCommentRepository? comments,
  SampleNeighborRepository? neighbors,
  SampleNotificationRepository? notifications,
  SampleNeighborhoodRepository? neighborhood,
  PlaceRepository? places,
  VideoPlaybackFactory? playbackFactory,
  VideoRecorderFactory? recorderFactory,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final likeRepository = likes ?? SampleLikeRepository();

  // 앱과 같은 경로 표에 [home]을 하단 탭 자리에 둔다. 칸을 누르면 칸의 영상 화면이 열린다.
  final router = buildAppRouter(home: (_) => home);
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      // 테스트에는 카메라와 영상 재생 장치가 없으니 따로 주지 않아도 가짜를 쓴다.
      overrides: fakeOverrides(
        playbackFactory: playbackFactory,
        recorderFactory: recorderFactory,
        likes: likeRepository,
        seen: seen,
        comments: comments,
        neighbors: neighbors,
        notifications: notifications,
        neighborhood: neighborhood,
        places: places,
      ),
      child: MaterialApp.router(
        theme: buildAppTheme(AccentPreset.pink),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  // 좋아요처럼 지켜보는 값은 지켜보기 시작한 다음 차례에 도착한다.
  await tester.pump();
  return likeRepository;
}

/// 화면 전환이 끝날 만큼 시간을 보낸다.
///
/// 지도와 영상 화면에는 끝나지 않는 움직임이 있어서 pumpAndSettle을 쓸 수 없다.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// 화면에서 [icon]을 그린 곳을 찾는다.
Finder findIcon(MonoonIcons icon) => find.byWidgetPredicate(
  (widget) => widget is MonoonIcon && widget.icon == icon,
  description: '아이콘 $icon',
);
