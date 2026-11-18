import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/entities/place_tag.dart';

import '../../support/test_app.dart';

const _seongsu = MyPlace(cellId: 'center', cellName: '성수역', areaName: '성수2가');
const _pangyo = MyPlace(cellId: 'pangyo', cellName: '삼평동', areaName: '삼평동');

Neighborhood _seongsuNeighborhood() => Neighborhood(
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

Neighborhood _pangyoNeighborhood() => Neighborhood(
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

/// 성수와 판교 두 곳만 있는 예시 저장소. 같은 곳이면 언제나 같은 동네를 받아 온다.
SampleNeighborhoodRepository _repository({Neighborhood? seongsu}) {
  final seongsuBase = seongsu ?? _seongsuNeighborhood();
  final pangyoBase = _pangyoNeighborhood();
  return SampleNeighborhoodRepository(
    around: (place) => place == _pangyo ? pangyoBase : seongsuBase,
  );
}

/// [place]를 가운데 둔 지금의 동네.
Future<Neighborhood> _around(
  SampleNeighborhoodRepository repository,
  MyPlace place,
) => repository.watchAround(place).first;

MapCell _myCell(Neighborhood neighborhood) =>
    neighborhood.cells[HexOffset.center]!;

Future<void> _post(
  SampleNeighborhoodRepository repository, {
  MyPlace place = _seongsu,
  String caption = '',
}) => repository.postVideo(
  place: place,
  filePath: '/fake/video.mp4',
  length: Duration.zero,
  caption: caption,
);

void main() {
  group('지켜보기', () {
    test('지켜보기 시작하면 지금 동네를 먼저 낸다', () async {
      final repository = _repository();
      final seen = <Neighborhood>[];

      final subscription = repository.watchAround(_seongsu).listen(seen.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      expect(seen, hasLength(1));
      expect(seen.single.areaName, '성수2가');
    });

    test('영상을 올리면 지켜보는 쪽에 바뀐 동네를 낸다', () async {
      final repository = _repository();
      final seen = <Neighborhood>[];
      final subscription = repository.watchAround(_seongsu).listen(seen.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      await _post(repository, caption: '방금 찍은 영상');

      expect(seen, hasLength(2));
      expect(_myCell(seen.last).videoCount, 87);
    });
  });

  group('영상 올리기', () {
    test('올린 영상은 내 칸의 맨 앞에 들어가고 영상 개수가 하나 는다', () async {
      final repository = _repository();

      final video = await repository.postVideo(
        place: _seongsu,
        filePath: '/fake/video.mp4',
        length: const Duration(milliseconds: 3200),
        caption: '방금 찍은 영상',
        now: testNow,
      );
      final cell = _myCell(await _around(repository, _seongsu));

      expect(cell.videoCount, 87);
      expect(cell.posts.first, video);
      expect(cell.posts.map((p) => p.caption), ['방금 찍은 영상', '있던 영상']);
    });

    test('올린 영상에는 내 정보와 찍은 칸, 길이, 파일 경로가 들어간다', () async {
      final repository = _repository();

      final video = await repository.postVideo(
        place: _seongsu,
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

    test('여러 번 올려도 영상마다 구분하는 값이 다르다', () async {
      final repository = _repository();

      final ids = <String>{};
      for (var i = 0; i < 3; i++) {
        final video = await repository.postVideo(
          place: _seongsu,
          filePath: '/fake/$i.mp4',
          length: Duration.zero,
          caption: '',
        );
        ids.add(video.id);
      }

      expect(ids, hasLength(3));
      expect(_myCell(await _around(repository, _seongsu)).videoCount, 89);
    });

    test('다른 칸은 그대로다', () async {
      final base = _seongsuNeighborhood();
      final repository = _repository(seongsu: base);

      await _post(repository);

      expect(
        (await _around(repository, _seongsu)).cells[HexOffset.northWest],
        same(base.cells[HexOffset.northWest]),
      );
    });

    test('받아 온 동네는 바꾸지 않는다', () async {
      final base = _seongsuNeighborhood();
      final repository = _repository(seongsu: base);

      await _post(repository);

      expect(base.cells[HexOffset.center]!.videoCount, 86);
      expect(base.cells[HexOffset.center]!.posts, hasLength(1));
    });

    test('내가 올린 영상도 한 사람의 영상으로 모아 볼 수 있다', () async {
      final repository = _repository();

      final a = await repository.postVideo(
        place: _seongsu,
        filePath: '/a.mp4',
        length: Duration.zero,
        caption: '가',
      );
      final b = await repository.postVideo(
        place: _seongsu,
        filePath: '/b.mp4',
        length: Duration.zero,
        caption: '나',
      );

      expect(
        (await _around(repository, _seongsu)).recentBy(myAuthorId),
        unorderedEquals([a, b]),
      );
    });
  });

  group('내가 있는 칸이 바뀌면', () {
    test('새 곳을 가운데 둔 동네를 보여준다', () async {
      final repository = _repository();

      final neighborhood = await _around(repository, _pangyo);

      expect(neighborhood.areaName, '삼평동');
      expect(_myCell(neighborhood).id, 'pangyo');
      expect(_myCell(neighborhood).name, '삼평동');
    });

    test('이전 칸에서 올린 내 영상은 새 칸에 끼워 넣지 않는다', () async {
      final repository = _repository();
      final before = await repository.postVideo(
        place: _seongsu,
        filePath: '/a.mp4',
        length: Duration.zero,
        caption: '성수에서',
      );

      final cell = _myCell(await _around(repository, _pangyo));

      expect(cell.videoCount, 3);
      expect(cell.posts.map((p) => p.caption), ['판교 영상']);
      // 찍은 순간의 칸과 동 이름은 그대로다.
      expect(before.cellId, 'center');
      expect(before.areaName, '성수2가');
    });

    test('이전 칸에서 올린 내 영상도 내 영상을 모아 볼 때는 보인다', () async {
      final repository = _repository();
      final before = await repository.postVideo(
        place: _seongsu,
        filePath: '/a.mp4',
        length: Duration.zero,
        caption: '성수에서',
      );
      final after = await repository.postVideo(
        place: _pangyo,
        filePath: '/b.mp4',
        length: Duration.zero,
        caption: '판교에서',
      );

      final neighborhood = await _around(repository, _pangyo);

      expect(after.cellId, 'pangyo');
      expect(after.areaName, '삼평동');
      expect(_myCell(neighborhood).videoCount, 4);
      expect(_myCell(neighborhood).posts.first, after);
      expect(
        neighborhood.recentBy(myAuthorId),
        unorderedEquals([before, after]),
      );
    });

    test('찍은 뒤에 칸이 바뀌어도, 영상은 찍은 칸의 영상으로 올라간다', () async {
      final repository = _repository();

      // 성수에서 찍고, 올리기 전에 판교로 옮겼다.
      final video = await repository.postVideo(
        place: _seongsu,
        filePath: '/a.mp4',
        length: Duration.zero,
        caption: '성수에서',
      );
      final pangyo = await _around(repository, _pangyo);

      expect(video.cellId, 'center');
      expect(video.areaName, '성수2가');
      // 지금 있는 판교 칸에는 끼워 넣지 않는다.
      expect(_myCell(pangyo).videoCount, 3);
      expect(_myCell(pangyo).posts, isNot(contains(video)));
      expect(pangyo.recentBy(myAuthorId), [video]);
    });

    test('원래 칸으로 돌아오면 거기서 올린 내 영상이 다시 내 칸에 보인다', () async {
      final repository = _repository();
      final video = await repository.postVideo(
        place: _seongsu,
        filePath: '/a.mp4',
        length: Duration.zero,
        caption: '성수에서',
      );

      await _around(repository, _pangyo);
      final cell = _myCell(await _around(repository, _seongsu));

      expect(cell.posts.first, video);
      expect(cell.videoCount, 87);
    });
  });

  group('장소 태그', () {
    const tag = PlaceTag(
      id: 'semas-1',
      name: '골목 빵집',
      category: '빵/도넛',
      cellId: 'center',
    );

    test('붙인 장소는 올린 영상에 남고, 좋아요를 받아도 그대로다', () async {
      final repository = _repository();
      final video = await repository.postVideo(
        place: _seongsu,
        filePath: '/a.mp4',
        length: const Duration(seconds: 3),
        caption: '빵 나왔어요',
        tag: tag,
      );
      expect(video.place, tag);

      repository.receiveLike(video.id);

      final mine = await repository.recentBy(myAuthorId);
      expect(mine.single.likes, 1);
      expect(mine.single.place, tag);
    });

    test('장소 없이 올리면 장소가 없다', () async {
      final repository = _repository();
      final video = await repository.postVideo(
        place: _seongsu,
        filePath: '/a.mp4',
        length: const Duration(seconds: 3),
        caption: '그냥 영상',
      );

      expect(video.place, isNull);
    });
  });
}
