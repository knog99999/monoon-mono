import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/video/like_controller.dart';
import 'package:monoon/features/video/model/video_post.dart';

import '../../support/test_app.dart';

void main() {
  group('올린 시간 표시', () {
    String age(Duration ago) => formatAge(testNow.subtract(ago), now: testNow);

    test('1분이 안 됐으면 방금이다', () {
      expect(age(Duration.zero), '방금');
      expect(age(const Duration(seconds: 59)), '방금');
    });

    test('1시간이 안 됐으면 분으로 보여준다', () {
      expect(age(const Duration(minutes: 1)), '1분 전');
      expect(age(const Duration(minutes: 59, seconds: 59)), '59분 전');
    });

    test('하루가 안 됐으면 시간으로 보여준다', () {
      expect(age(const Duration(hours: 1)), '1시간 전');
      expect(age(const Duration(hours: 23, minutes: 59)), '23시간 전');
    });

    test('하루가 넘으면 일로 보여준다', () {
      expect(age(const Duration(hours: 24)), '1일 전');
      expect(age(const Duration(days: 6, hours: 5)), '6일 전');
    });
  });

  group('정렬', () {
    final old = testVideo('오래된 인기', likes: 40, minutesAgo: 300);
    final mid = testVideo('중간', likes: 10, minutesAgo: 60);
    final fresh = testVideo('최신', likes: 2, minutesAgo: 3);
    final tied = testVideo('동점인데 더 최신', likes: 10, minutesAgo: 20);
    final videos = [mid, fresh, old, tied];

    int base(VideoPost video) => video.likes;

    test('인기순은 좋아요가 많은 순서이고, 같으면 최신 영상이 먼저다', () {
      expect(sortVideos(videos, VideoSort.popular, likesOf: base), [
        old,
        tied,
        mid,
        fresh,
      ]);
    });

    test('최신순은 최근에 올린 순서다', () {
      expect(sortVideos(videos, VideoSort.newest, likesOf: base), [
        fresh,
        tied,
        mid,
        old,
      ]);
    });

    test('인기순은 내가 누른 좋아요를 반영한다', () {
      final likes = LikeController()..toggle(mid);
      addTearDown(likes.dispose);

      // 중간(10+1)이 동점이던 영상(10)을 앞선다.
      expect(sortVideos(videos, VideoSort.popular, likesOf: likes.likesOf), [
        old,
        mid,
        tied,
        fresh,
      ]);
    });

    test('원래 목록의 순서는 바꾸지 않는다', () {
      sortVideos(videos, VideoSort.popular, likesOf: base);
      expect(videos, [mid, fresh, old, tied]);
    });
  });

  group('좋아요', () {
    test('누르면 한 개 늘고, 다시 누르면 원래대로 돌아온다', () {
      final likes = LikeController();
      addTearDown(likes.dispose);
      final video = testVideo('영상', likes: 7);

      expect(likes.isLiked(video), isFalse);
      expect(likes.likesOf(video), 7);

      likes.toggle(video);
      expect(likes.isLiked(video), isTrue);
      expect(likes.likesOf(video), 8);

      likes.toggle(video);
      expect(likes.isLiked(video), isFalse);
      expect(likes.likesOf(video), 7);
    });

    test('한 영상의 좋아요는 다른 영상에 영향을 주지 않는다', () {
      final likes = LikeController();
      addTearDown(likes.dispose);
      final a = testVideo('가', likes: 1);
      final b = testVideo('나', likes: 1);

      likes.toggle(a);

      expect(likes.likesOf(a), 2);
      expect(likes.likesOf(b), 1);
    });

    test('바뀔 때마다 듣는 쪽에 알린다', () {
      final likes = LikeController();
      addTearDown(likes.dispose);
      var notified = 0;
      likes.addListener(() => notified++);

      final video = testVideo('영상');
      likes.toggle(video);
      likes.toggle(video);

      expect(notified, 2);
    });
  });
}
