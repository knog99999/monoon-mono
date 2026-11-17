import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/location/my_place.dart';
import 'package:monoon/features/map/data/sample_neighborhood.dart';
import 'package:monoon/features/map/model/map_cell.dart';
import 'package:monoon/features/map/neighborhood_store.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';

import '../../support/test_app.dart';

Neighborhood _neighborhood() => Neighborhood(
  areaName: '성수2가',
  cells: {
    HexOffset.center: MapCell(
      id: 'center',
      name: '성수역',
      videoCount: 86,
      posts: [testVideo('있던 영상', cellId: 'center')],
    ),
    HexOffset.northWest: MapCell(
      id: 'nw',
      name: '서울숲',
      videoCount: 128,
      posts: [testVideo('옆 칸 영상', cellId: 'nw')],
    ),
  },
);

void main() {
  test('올린 영상은 내 칸의 맨 앞에 들어가고 영상 개수가 하나 는다', () {
    final store = NeighborhoodStore(_neighborhood());
    addTearDown(store.dispose);

    final video = store.addMyVideo(
      place: store.myPlace,
      filePath: '/fake/video.mp4',
      length: const Duration(milliseconds: 3200),
      caption: '방금 찍은 영상',
      now: testNow,
    );

    expect(store.myCell.videoCount, 87);
    expect(store.myCell.posts.first, video);
    expect(store.myCell.posts.map((p) => p.caption), ['방금 찍은 영상', '있던 영상']);
  });

  test('올린 영상에는 내 정보와 찍은 칸, 길이, 파일 경로가 들어간다', () {
    final store = NeighborhoodStore(_neighborhood());
    addTearDown(store.dispose);

    final video = store.addMyVideo(
      place: store.myPlace,
      filePath: '/fake/video.mp4',
      length: const Duration(milliseconds: 3200),
      caption: '',
      now: testNow,
    );

    expect(video.authorId, myAuthorId);
    expect(video.author, myAuthorName);
    expect(video.cellId, 'center');
    expect(video.areaName, '성수2가');
    expect(video.postedAt, testNow);
    expect(video.likes, 0);
    expect(video.length, const Duration(milliseconds: 3200));
    expect(video.filePath, '/fake/video.mp4');
    expect(video.caption, isEmpty);
  });

  test('여러 번 올려도 영상마다 구분하는 값이 다르다', () {
    final store = NeighborhoodStore(_neighborhood());
    addTearDown(store.dispose);

    final ids = [
      for (var i = 0; i < 3; i++)
        store
            .addMyVideo(
              place: store.myPlace,
              filePath: '/fake/$i.mp4',
              length: Duration.zero,
              caption: '',
            )
            .id,
    ];

    expect(ids.toSet(), hasLength(3));
    expect(store.myCell.videoCount, 89);
  });

  test('다른 칸은 그대로다', () {
    final store = NeighborhoodStore(_neighborhood());
    addTearDown(store.dispose);
    final before = store.neighborhood.cells[HexOffset.northWest];

    store.addMyVideo(
      place: store.myPlace,
      filePath: '/fake/video.mp4',
      length: Duration.zero,
      caption: '',
    );

    expect(store.neighborhood.cells[HexOffset.northWest], same(before));
  });

  test('처음에 넘겨받은 동네는 바꾸지 않는다', () {
    final original = _neighborhood();
    final store = NeighborhoodStore(original);
    addTearDown(store.dispose);

    store.addMyVideo(
      place: store.myPlace,
      filePath: '/fake/video.mp4',
      length: Duration.zero,
      caption: '',
    );

    expect(original.cells[HexOffset.center]!.videoCount, 86);
    expect(original.cells[HexOffset.center]!.posts, hasLength(1));
  });

  test('영상을 올리면 듣는 쪽에 알린다', () {
    final store = NeighborhoodStore(_neighborhood());
    addTearDown(store.dispose);
    var notified = 0;
    store.addListener(() => notified++);

    store.addMyVideo(
      place: store.myPlace,
      filePath: '/fake/video.mp4',
      length: Duration.zero,
      caption: '',
    );

    expect(notified, 1);
  });

  group('내가 있는 칸이 바뀌면', () {
    Neighborhood elsewhere() => Neighborhood(
      areaName: '삼평동',
      cells: {
        HexOffset.center: MapCell(
          id: 'pangyo',
          name: '삼평동',
          videoCount: 3,
          posts: [testVideo('판교 영상', cellId: 'pangyo')],
        ),
      },
    );

    test('새 동네를 보여주고 듣는 쪽에 알린다', () {
      final store = NeighborhoodStore(_neighborhood());
      addTearDown(store.dispose);
      var notified = 0;
      store.addListener(() => notified++);

      store.show(elsewhere());

      expect(store.neighborhood.areaName, '삼평동');
      expect(store.myCell.id, 'pangyo');
      expect(store.myCell.name, '삼평동');
      expect(notified, 1);
    });

    test('이전 칸에서 올린 내 영상은 새 칸에 끼워 넣지 않는다', () {
      final store = NeighborhoodStore(_neighborhood());
      addTearDown(store.dispose);
      final before = store.addMyVideo(
        place: store.myPlace,
        filePath: '/a.mp4',
        length: Duration.zero,
        caption: '성수에서',
      );

      store.show(elsewhere());

      expect(store.myCell.videoCount, 3);
      expect(store.myCell.posts.map((p) => p.caption), ['판교 영상']);
      // 찍은 순간의 칸과 동 이름은 그대로다.
      expect(before.cellId, 'center');
      expect(before.areaName, '성수2가');
    });

    test('이전 칸에서 올린 내 영상도 내 영상을 모아 볼 때는 보인다', () {
      final store = NeighborhoodStore(_neighborhood());
      addTearDown(store.dispose);
      final before = store.addMyVideo(
        place: store.myPlace,
        filePath: '/a.mp4',
        length: Duration.zero,
        caption: '성수에서',
      );

      store.show(elsewhere());
      final after = store.addMyVideo(
        place: store.myPlace,
        filePath: '/b.mp4',
        length: Duration.zero,
        caption: '판교에서',
      );

      expect(after.cellId, 'pangyo');
      expect(after.areaName, '삼평동');
      expect(store.myCell.videoCount, 4);
      expect(store.myCell.posts.first, after);
      expect(
        store.neighborhood.recentBy(myAuthorId),
        unorderedEquals([before, after]),
      );
    });

    test('찍은 뒤에 칸이 바뀌어도, 영상은 찍은 칸의 영상으로 올라간다', () {
      final store = NeighborhoodStore(_neighborhood());
      addTearDown(store.dispose);

      // 성수에서 찍고, 올리기 전에 판교로 옮겼다.
      final recordedAt = store.myPlace;
      store.show(elsewhere());
      final video = store.addMyVideo(
        place: recordedAt,
        filePath: '/a.mp4',
        length: Duration.zero,
        caption: '성수에서',
      );

      expect(video.cellId, 'center');
      expect(video.areaName, '성수2가');
      // 지금 있는 판교 칸에는 끼워 넣지 않는다.
      expect(store.myCell.videoCount, 3);
      expect(store.myCell.posts, isNot(contains(video)));
      expect(store.neighborhood.recentBy(myAuthorId), [video]);
    });

    test('내가 지금 있는 곳은 보여주는 동네의 내 칸과 동 이름이다', () {
      final store = NeighborhoodStore(_neighborhood());
      addTearDown(store.dispose);

      expect(
        store.myPlace,
        const MyPlace(cellId: 'center', cellName: '성수역', areaName: '성수2가'),
      );

      store.show(elsewhere());

      expect(
        store.myPlace,
        const MyPlace(cellId: 'pangyo', cellName: '삼평동', areaName: '삼평동'),
      );
    });

    test('원래 칸으로 돌아오면 거기서 올린 내 영상이 다시 내 칸에 보인다', () {
      final store = NeighborhoodStore(_neighborhood());
      addTearDown(store.dispose);
      final video = store.addMyVideo(
        place: store.myPlace,
        filePath: '/a.mp4',
        length: Duration.zero,
        caption: '성수에서',
      );

      store.show(elsewhere());
      store.show(_neighborhood());

      expect(store.myCell.posts.first, video);
      expect(store.myCell.videoCount, 87);
    });
  });

  group('예시 동네', () {
    const place = MyPlace(
      cellId: '8830e1d8c9fffff',
      cellName: '삼평동',
      areaName: '삼평동',
    );

    test('내 칸의 구분값과 이름, 동 이름은 내가 있는 곳을 따른다', () {
      final neighborhood = sampleNeighborhoodAt(place);
      final center = neighborhood.cells[HexOffset.center]!;

      expect(neighborhood.areaName, '삼평동');
      expect(center.id, '8830e1d8c9fffff');
      expect(center.name, '삼평동');
    });

    test('내 칸의 영상은 내 칸에서 올린 영상으로 표시된다', () {
      final center = sampleNeighborhoodAt(place).cells[HexOffset.center]!;

      expect(center.posts, isNotEmpty);
      for (final post in center.posts) {
        expect(post.cellId, '8830e1d8c9fffff');
        expect(post.areaName, '삼평동');
      }
    });

    test('둘레의 칸과 영상은 예시 그대로다', () {
      final neighborhood = sampleNeighborhoodAt(place);

      expect(neighborhood.cells, hasLength(sampleNeighborhood.cells.length));
      for (final slot in sampleNeighborhood.cells.keys) {
        if (slot == HexOffset.center) continue;
        expect(neighborhood.cells[slot], same(sampleNeighborhood.cells[slot]));
      }
      expect(neighborhood.elsewhere, same(sampleNeighborhood.elsewhere));
    });

    test('다시 만들어도 영상을 구분하는 값이 같아서 좋아요와 본 기록이 이어진다', () {
      final first = sampleNeighborhoodAt(place).cells[HexOffset.center]!;
      final again = sampleNeighborhoodAt(place).cells[HexOffset.center]!;

      expect(
        again.posts.map((p) => p.id).toList(),
        first.posts.map((p) => p.id).toList(),
      );
      expect(
        first.posts.map((p) => p.id).toList(),
        sampleNeighborhood.cells[HexOffset.center]!.posts
            .map((p) => p.id)
            .toList(),
      );
    });

    test('예시로 쓰는 곳을 넣으면 원래 예시 동네와 같다', () {
      final neighborhood = sampleNeighborhoodAt(samplePlace);
      final center = neighborhood.cells[HexOffset.center]!;
      final original = sampleNeighborhood.cells[HexOffset.center]!;

      expect(neighborhood.areaName, sampleNeighborhood.areaName);
      expect(center.id, original.id);
      expect(center.name, original.name);
      expect(center.videoCount, original.videoCount);
    });
  });

  test('내가 올린 영상도 한 사람의 영상으로 모아 볼 수 있다', () {
    final store = NeighborhoodStore(_neighborhood());
    addTearDown(store.dispose);

    final a = store.addMyVideo(
      place: store.myPlace,
      filePath: '/a.mp4',
      length: Duration.zero,
      caption: '가',
    );
    final b = store.addMyVideo(
      place: store.myPlace,
      filePath: '/b.mp4',
      length: Duration.zero,
      caption: '나',
    );

    expect(store.neighborhood.recentBy(myAuthorId), unorderedEquals([a, b]));
  });
}
