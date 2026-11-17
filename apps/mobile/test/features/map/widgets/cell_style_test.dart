import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/features/map/widgets/cell_style.dart';
import 'package:monoon/features/map/widgets/rising_posts.dart';
import 'package:monoon/features/viewing/viewmodels/like_controller.dart';

import '../../../support/test_app.dart';

const _accent = Color(0xFFFF2E93);
const _ink = Color(0xFF111111);

CellBorder _border(int heat, {bool mine = false}) =>
    cellBorder(heat: heat, mine: mine, accent: _accent, ink: _ink);

void main() {
  group('칸 테두리', () {
    test('좋아요가 많은 칸일수록 진하고 두껍다', () {
      final cold = _border(2);
      final warm = _border(18);
      final hot = _border(42);

      expect(warm.width, greaterThan(cold.width));
      expect(hot.width, greaterThan(warm.width));
      expect(warm.color.a, greaterThan(cold.color.a));
      expect(hot.color.a, greaterThan(warm.color.a));
    });

    test('아무리 좋아요가 많아도 굵기와 진하기에는 상한이 있다', () {
      final veryHot = _border(100000);
      expect(veryHot.width, closeTo(6.0, 0.001));
      expect(veryHot.color.a, closeTo(1.0, 0.001));
    });

    test('내 칸은 강조 색이 아니라 검은 테두리다', () {
      final mine = _border(42, mine: true);
      expect(mine.color, _ink);
    });
  });

  group('칸의 뜨거운 정도', () {
    final hot = testVideo('둘', likes: 31);
    final cell = MapCell(
      id: 'a',
      name: '가',
      videoCount: 3,
      posts: [testVideo('하나', likes: 4), hot, testVideo('셋', likes: 9)],
    );

    test('가장 좋아요가 많은 영상의 좋아요 수다', () {
      expect(cell.heat(), 31);
    });

    test('내가 누른 좋아요를 반영할 수 있다', () {
      final likes = LikeController()..toggle(hot);
      addTearDown(likes.dispose);

      expect(cell.heat(likesOf: likes.likesOf), 32);
      expect(cell.heat(), 31);
    });

    test('영상이 없으면 0이다', () {
      const empty = MapCell(id: 'a', name: '가', videoCount: 0, posts: []);
      expect(empty.heat(), 0);
    });
  });

  group('떠오르는 글의 순서', () {
    test('최신 글과 좋아요 많은 글을 번갈아 띄운다', () {
      final a = testVideo('가', likes: 1, minutesAgo: 1);
      final b = testVideo('나', likes: 5, minutesAgo: 2);
      final c = testVideo('다', likes: 50, minutesAgo: 3);
      final d = testVideo('라', likes: 10, minutesAgo: 4);

      // 최신순: 가, 나, 다, 라 / 좋아요순: 다, 라, 나, 가
      // 넣는 순서와 상관없이 올린 시간으로 최신순을 정한다.
      final sequence = risingSequence([c, a, d, b]);

      // 짝을 지으면 (가, 다) (나, 라) (다, 나) (라, 가)이고,
      // 마지막 '가'는 다시 반복할 때 처음의 '가'와 이어지므로 빠진다.
      expect(sequence.map((p) => p.caption), [
        '가',
        '다',
        '나',
        '라',
        '다',
        '나',
        '라',
      ]);
    });

    test('가장 최신 글이 좋아요도 가장 많아도 같은 글이 연달아 나오지 않는다', () {
      final sequence = risingSequence([
        testVideo('최신이자 인기', likes: 35, minutesAgo: 1),
        testVideo('둘째', likes: 14, minutesAgo: 2),
        testVideo('셋째', likes: 8, minutesAgo: 3),
      ]);

      expect(sequence, isNotEmpty);
      for (var i = 0; i < sequence.length; i++) {
        final next = sequence[(i + 1) % sequence.length];
        expect(identical(sequence[i], next), isFalse, reason: '$i번째');
      }
    });

    test('영상이 하나뿐이면 그 하나만 반복한다', () {
      final only = testVideo('하나', likes: 3);
      expect(risingSequence([only]), [same(only)]);
    });

    test('영상이 없으면 빈 목록이다', () {
      expect(risingSequence(const []), isEmpty);
    });
  });
}
