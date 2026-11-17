import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/video/like_controller.dart';
import 'package:monoon/features/video/model/story.dart';
import 'package:monoon/features/video/model/video_post.dart';

import '../../support/test_app.dart';

void main() {
  // '수'는 이 칸에 두 개, 다른 칸에 한 개를 올렸다.
  final suHot = testVideo('벚꽃', likes: 35, author: '수', minutesAgo: 25);
  final suDeer = testVideo('사슴', likes: 11, author: '수', minutesAgo: 90);
  final suElsewhere = testVideo(
    '출근길',
    likes: 4,
    author: '수',
    minutesAgo: 600,
    cellId: 'far',
    areaName: '역삼동',
  );
  final on = testVideo('버스킹', likes: 14, author: '온', minutesAgo: 70);
  final bom = testVideo('돗자리', likes: 5, author: '봄', minutesAgo: 3);

  final cellVideos = [suDeer, on, suHot, bom];
  final everything = [...cellVideos, suElsewhere];

  Iterable<VideoPost> recentBy(String authorId) =>
      everything.where((video) => video.authorId == authorId);

  int base(VideoPost video) => video.likes;

  List<Story> stories() =>
      storiesOfCell(cellVideos: cellVideos, recentBy: recentBy, likesOf: base);

  Story storyOf(String author) =>
      stories().singleWhere((story) => story.author == author);

  group('묶기', () {
    test('한 사람이 이 칸에 올린 영상은 하나로 묶인다', () {
      expect(stories().map((s) => s.author).toSet(), {'수', '온', '봄'});
      expect(stories(), hasLength(3));
    });

    test('묶음에는 그 사람이 다른 칸에 올린 영상도 올린 순서대로 들어 있다', () {
      expect(storyOf('수').videos, [suElsewhere, suDeer, suHot]);
    });

    test('처음 보여줄 영상은 이 칸에서 좋아요가 가장 많은 영상이다', () {
      final su = storyOf('수');

      expect(su.entry, suHot);
      expect(su.entryIndex, 2);
    });

    test('다른 칸의 영상은 좋아요가 더 많아도 처음 보여줄 영상이 되지 않는다', () {
      final viral = testVideo(
        '다른 칸 인기',
        likes: 999,
        author: '수',
        minutesAgo: 300,
        cellId: 'far',
        areaName: '역삼동',
      );

      final su = storiesOfCell(
        cellVideos: cellVideos,
        recentBy: (id) => [...recentBy(id), if (id == viral.authorId) viral],
        likesOf: base,
      ).singleWhere((story) => story.author == '수');

      expect(su.entry, suHot);
      expect(su.videos, contains(viral));
    });

    test('처음 보여줄 영상은 내가 누른 좋아요를 반영한다', () {
      final a = testVideo('가1', likes: 10, author: '갑', minutesAgo: 10);
      final b = testVideo('가2', likes: 10, author: '갑', minutesAgo: 20);
      final likes = LikeController()..toggle(b);
      addTearDown(likes.dispose);

      final result = storiesOfCell(
        cellVideos: [a, b],
        recentBy: (_) => [a, b],
        likesOf: likes.likesOf,
      );

      // 좋아요를 누른 영상(10+1)부터 보여준다.
      expect(result.single.entry, b);
    });

    test('모아 온 목록에 이 칸의 영상이 빠져 있어도 묶음에는 들어간다', () {
      final su = storiesOfCell(
        cellVideos: cellVideos,
        recentBy: (_) => const [],
        likesOf: base,
      ).singleWhere((story) => story.author == '수');

      expect(su.videos, [suDeer, suHot]);
      expect(su.entry, suHot);
    });

    test('같은 영상이 두 번 들어가지 않는다', () {
      final su = storyOf('수');

      expect(su.videos.map((v) => v.id).toSet(), hasLength(su.videos.length));
    });
  });

  group('재생 순서', () {
    test('가장 최근에 올린 사람이 처음이고, 좋아요가 가장 많은 사람이 그다음이다', () {
      // 최근 순서: 봄(3분 전), 수(25분 전), 온(70분 전)
      // 좋아요 순서: 수(35), 온(14), 봄(5)
      expect(stories().map((s) => s.author), ['봄', '수', '온']);
    });

    test('최근에 올린 사람과 좋아요가 많은 사람을 번갈아 놓는다', () {
      // 최근 순서: 가, 나, 다, 라, 마 / 좋아요 순서: 마, 라, 다, 나, 가
      final videos = [
        testVideo('가', likes: 1, author: '가', minutesAgo: 1),
        testVideo('나', likes: 2, author: '나', minutesAgo: 2),
        testVideo('다', likes: 3, author: '다', minutesAgo: 3),
        testVideo('라', likes: 4, author: '라', minutesAgo: 4),
        testVideo('마', likes: 5, author: '마', minutesAgo: 5),
      ];

      final result = storiesOfCell(
        cellVideos: videos,
        recentBy: (id) => videos.where((v) => v.authorId == id),
        likesOf: base,
      );

      // 짝을 지으면 (가, 마) (나, 라) (다, 다) ...이고 이미 나온 사람은 건너뛴다.
      expect(result.map((s) => s.author), ['가', '마', '나', '라', '다']);
    });

    test('한 사람은 한 번만 나온다', () {
      final authors = stories().map((s) => s.authorId).toList();

      expect(authors.toSet(), hasLength(authors.length));
    });

    test('최근 순서는 그 사람이 이 칸에 가장 최근에 올린 시각으로 정한다', () {
      // '수'가 다른 칸에 방금 올린 영상은 이 칸의 순서에 영향을 주지 않는다.
      final suJustNowElsewhere = testVideo(
        '방금 다른 칸',
        author: '수',
        minutesAgo: 0,
        cellId: 'far',
        areaName: '역삼동',
      );

      final result = storiesOfCell(
        cellVideos: cellVideos,
        recentBy: (id) => [
          ...recentBy(id),
          if (id == suJustNowElsewhere.authorId) suJustNowElsewhere,
        ],
        likesOf: base,
      );

      expect(result.first.author, '봄');
    });

    test('좋아요 순서는 내가 누른 좋아요를 반영한다', () {
      // 최근 순서: 가, 나, 다 / 좋아요가 모두 같아서 좋아요 순서도 가, 나, 다
      final a = testVideo('가', likes: 5, author: '가', minutesAgo: 1);
      final b = testVideo('나', likes: 5, author: '나', minutesAgo: 2);
      final c = testVideo('다', likes: 5, author: '다', minutesAgo: 3);
      final videos = [a, b, c];
      final likes = LikeController()..toggle(c);
      addTearDown(likes.dispose);

      List<String> order(int Function(VideoPost) likesOf) => storiesOfCell(
        cellVideos: videos,
        recentBy: (id) => videos.where((v) => v.authorId == id),
        likesOf: likesOf,
      ).map((s) => s.author).toList();

      expect(order(base), ['가', '나', '다']);
      // '다'에 좋아요를 누르면 좋아요가 가장 많아져 두 번째로 올라온다.
      expect(order(likes.likesOf), ['가', '다', '나']);
    });

    test('영상이 없는 칸은 빈 목록이다', () {
      expect(
        storiesOfCell(cellVideos: const [], recentBy: recentBy, likesOf: base),
        isEmpty,
      );
    });
  });
}
