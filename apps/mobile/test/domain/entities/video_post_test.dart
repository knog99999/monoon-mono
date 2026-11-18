import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/domain/entities/video_post.dart';

import '../../support/test_app.dart';

void main() {
  group('재생할 영상이 있는 곳', () {
    test('기기의 파일이 있으면 파일을 쓴다', () {
      final video = testVideo(
        '영상',
        filePath: '/mine.mp4',
        videoUrl: 'https://example.com/a.mp4',
      );
      expect(video.source, '/mine.mp4');
    });

    test('파일이 없으면 주소를 쓴다', () {
      final video = testVideo('영상', videoUrl: 'https://example.com/a.mp4');
      expect(video.source, 'https://example.com/a.mp4');
    });

    test('둘 다 없으면 없다', () {
      expect(testVideo('영상').source, isNull);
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
      final likes = const MyLikes().toggled(mid.id);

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
}
