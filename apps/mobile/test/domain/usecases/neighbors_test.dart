import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_neighbor_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/usecases/neighbors.dart';

import '../../support/test_app.dart';

void main() {
  final suOld = testVideo('예전', author: '수', minutesAgo: 300);
  final suNew = testVideo('최근', author: '수', minutesAgo: 10);
  final taeMid = testVideo('중간', author: '태', minutesAgo: 60);
  final other = testVideo('남', author: '남', minutesAgo: 1);
  final neighborhood = SampleNeighborhoodRepository(
    around: (_) => Neighborhood(
      areaName: '성수2가',
      cells: {
        HexOffset.center: MapCell(
          id: testCellId,
          name: '성수역',
          videoCount: 4,
          posts: [suOld, suNew, taeMid, other],
        ),
      },
    ),
  );

  group('이웃의 영상', () {
    test('이웃이 올린 영상만 최신순으로 모은다', () async {
      final neighbors = SampleNeighborRepository(seed: false);
      await neighbors.add(authorId: suOld.authorId, name: '수');
      await neighbors.add(authorId: taeMid.authorId, name: '태');

      final feed = await WatchNeighborFeed(
        neighbors: neighbors,
        neighborhood: neighborhood,
      )().first;

      expect(feed, [suNew, taeMid, suOld]);
    });

    test('이웃을 더하거나 빼면 다시 모은다', () async {
      final neighbors = SampleNeighborRepository(seed: false);
      final feeds = <List<Object>>[];
      final subscription = WatchNeighborFeed(
        neighbors: neighbors,
        neighborhood: neighborhood,
      )().listen(feeds.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      await neighbors.add(authorId: taeMid.authorId, name: '태');
      await pumpEventQueue();
      await neighbors.remove(taeMid.authorId);
      await pumpEventQueue();

      expect(feeds, [
        <Object>[],
        [taeMid],
        <Object>[],
      ]);
    });
  });

  group('한 사람의 영상', () {
    test('올린 순서대로 놓고, 고른 영상부터 보여준다', () async {
      final story = await OpenPerson(neighborhood)(
        suOld.authorId,
        videoId: suOld.id,
      );

      expect(story!.videos, [suOld, suNew]);
      expect(story.entry, suOld);
    });

    test('고른 영상이 없으면 가장 최근 영상부터 보여준다', () async {
      final story = await OpenPerson(neighborhood)(suOld.authorId);

      expect(story!.entry, suNew);
    });

    test('영상이 없는 사람이면 null이다', () async {
      expect(await OpenPerson(neighborhood)('nobody'), isNull);
    });
  });
}
