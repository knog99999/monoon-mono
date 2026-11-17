import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/map/model/map_cell.dart';
import 'package:monoon/features/map/widgets/cell_style.dart';
import 'package:monoon/features/map/widgets/rising_posts.dart';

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
    test('가장 좋아요가 많은 영상의 좋아요 수다', () {
      const cell = MapCell(
        id: 'a',
        name: '가',
        videoCount: 3,
        posts: [
          CellPost(caption: '하나', likes: 4),
          CellPost(caption: '둘', likes: 31),
          CellPost(caption: '셋', likes: 9),
        ],
      );
      expect(cell.heat, 31);
    });

    test('영상이 없으면 0이다', () {
      const cell = MapCell(id: 'a', name: '가', videoCount: 0, posts: []);
      expect(cell.heat, 0);
    });
  });

  group('떠오르는 글의 순서', () {
    test('최신 글과 좋아요 많은 글을 번갈아 띄운다', () {
      const a = CellPost(caption: '가', likes: 1);
      const b = CellPost(caption: '나', likes: 5);
      const c = CellPost(caption: '다', likes: 50);
      const d = CellPost(caption: '라', likes: 10);

      // 최신순: 가, 나, 다, 라 / 좋아요순: 다, 라, 나, 가
      final sequence = risingSequence([a, b, c, d]);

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
      const top = CellPost(caption: '최신이자 인기', likes: 35);
      const second = CellPost(caption: '둘째', likes: 14);
      const third = CellPost(caption: '셋째', likes: 8);

      final sequence = risingSequence([top, second, third]);

      expect(sequence, isNotEmpty);
      for (var i = 0; i < sequence.length; i++) {
        final next = sequence[(i + 1) % sequence.length];
        expect(identical(sequence[i], next), isFalse, reason: '$i번째');
      }
    });

    test('영상이 하나뿐이면 그 하나만 반복한다', () {
      const only = CellPost(caption: '하나', likes: 3);
      expect(risingSequence([only]), [same(only)]);
    });

    test('영상이 없으면 빈 목록이다', () {
      expect(risingSequence(const []), isEmpty);
    });
  });
}
