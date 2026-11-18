import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_seen_repository.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/domain/usecases/open_cell.dart';

import '../../support/test_app.dart';

void main() {
  final hot = testVideo('뜨거운', author: '가', likes: 30, minutesAgo: 60);
  final fresh = testVideo('새로운', author: '나', likes: 0, minutesAgo: 1);
  final cell = MapCell(
    id: testCellId,
    name: '성수역',
    videoCount: 2,
    posts: [hot, fresh],
  );
  final neighborhood = Neighborhood(areaName: '성수2가', cells: {});

  List<String> openOrder(SampleSeenRepository seen) => OpenCell(seen)(
    cell: cell,
    neighborhood: neighborhood,
    likes: const MyLikes(),
    now: testNow,
  ).map((story) => story.entry.author).toList();

  test('본 기록에 따라 아직 안 본 영상이 있는 사람이 먼저 온다', () {
    final seen = SampleSeenRepository();
    expect(openOrder(seen), hasLength(2));

    seen.markSeen(fresh.id);
    expect(openOrder(seen).first, '가');

    final other = SampleSeenRepository()..markSeen(hot.id);
    expect(openOrder(other).first, '나');
  });
}
