import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_like_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/data/sample/sample_seen_repository.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/usecases/open_cell.dart';

import '../../support/test_app.dart';

void main() {
  final hot = testVideo('뜨거운', author: '가', likes: 30, minutesAgo: 60);
  final fresh = testVideo('새로운', author: '나', likes: 0, minutesAgo: 1);
  final elsewhere = testVideo('다른 칸', author: '나', cellId: 'other');
  final neighborhood = Neighborhood(
    areaName: '성수2가',
    cells: {
      HexOffset.center: MapCell(
        id: testCellId,
        name: '성수역',
        videoCount: 2,
        posts: [hot, fresh],
      ),
    },
    elsewhere: [elsewhere],
  );

  OpenCell openCell(SampleSeenRepository seen) => OpenCell(
    neighborhood: SampleNeighborhoodRepository(around: (_) => neighborhood),
    likes: SampleLikeRepository(),
    seen: seen,
  );

  Future<List<String>> order(SampleSeenRepository seen) async =>
      (await openCell(seen)(
        testCellId,
        now: testNow,
      ))!.stories.map((story) => story.entry.author).toList();

  test('칸의 구분값으로 칸과 그 칸의 사람들을 찾는다', () async {
    final opened = await openCell(SampleSeenRepository())(
      testCellId,
      now: testNow,
    );

    expect(opened!.cell.name, '성수역');
    expect(opened.stories, hasLength(2));
  });

  test('다른 칸에서 올린 그 사람의 영상도 함께 넘겨 볼 수 있다', () async {
    final opened = await openCell(SampleSeenRepository())(
      testCellId,
      now: testNow,
    );
    final story = opened!.stories.singleWhere((s) => s.entry.author == '나');

    expect(story.videos, contains(elsewhere));
  });

  test('모르는 칸이면 null이다', () async {
    expect(
      await openCell(SampleSeenRepository())('없는 칸', now: testNow),
      isNull,
    );
  });

  test('여는 순간의 본 기록에 따라 아직 안 본 영상이 있는 사람이 먼저 온다', () async {
    final seen = SampleSeenRepository();

    seen.markSeen(fresh.id);
    seen.markSeen(elsewhere.id);
    expect((await order(seen)).first, '가');

    final other = SampleSeenRepository()..markSeen(hot.id);
    expect((await order(other)).first, '나');
  });
}
