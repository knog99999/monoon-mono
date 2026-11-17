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

  group('뜨거운 정도', () {
    double score(int likes, Duration ago) => hotScore(
      testVideo('영상', likes: likes, minutesAgo: ago.inMinutes),
      likes: likes,
      now: testNow,
    );

    test('좋아요에 1을 더한 값을 지난 시간에 2를 더한 값으로 나눈다', () {
      expect(score(0, Duration.zero), closeTo(0.5, 0.0001));
      expect(score(9, const Duration(hours: 3)), closeTo(2.0, 0.0001));
      expect(score(10, const Duration(minutes: 30)), closeTo(4.4, 0.0001));
    });

    test('같은 좋아요라도 오래된 영상일수록 낮다', () {
      expect(
        score(20, const Duration(hours: 1)),
        greaterThan(score(20, const Duration(hours: 5))),
      );
    });

    test('같은 시각에 올렸으면 좋아요가 많을수록 높다', () {
      expect(
        score(21, const Duration(hours: 1)),
        greaterThan(score(20, const Duration(hours: 1))),
      );
    });

    test('문서의 예시와 같다', () {
      // 20시간 전에 좋아요 100개(약 4.6)보다 10분 전에 좋아요 10개(약 5.1)가 더 뜨겁다.
      final old = score(100, const Duration(hours: 20));
      final fresh = score(10, const Duration(minutes: 10));

      expect(old, closeTo(4.59, 0.01));
      expect(fresh, closeTo(5.08, 0.01));
      expect(fresh, greaterThan(old));
    });

    test('올린 시각이 지금보다 뒤여도 값이 튀지 않는다', () {
      final future = testVideo('영상', likes: 3, minutesAgo: -30);

      expect(hotScore(future, likes: 3, now: testNow), closeTo(2.0, 0.0001));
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
