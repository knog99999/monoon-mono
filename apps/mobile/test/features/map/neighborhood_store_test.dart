import 'package:flutter_test/flutter_test.dart';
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
      filePath: '/fake/video.mp4',
      length: Duration.zero,
      caption: '',
    );

    expect(notified, 1);
  });

  test('내가 올린 영상도 한 사람의 영상으로 모아 볼 수 있다', () {
    final store = NeighborhoodStore(_neighborhood());
    addTearDown(store.dispose);

    final a = store.addMyVideo(
      filePath: '/a.mp4',
      length: Duration.zero,
      caption: '가',
    );
    final b = store.addMyVideo(
      filePath: '/b.mp4',
      length: Duration.zero,
      caption: '나',
    );

    expect(store.neighborhood.recentBy(myAuthorId), unorderedEquals([a, b]));
  });
}
