import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_neighbor_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/domain/entities/neighbor.dart';

void main() {
  Future<NeighborStatus> status(SampleNeighborRepository r, String id) =>
      r.watchStatus(id).first;

  test('추가한 순서대로 이웃이 쌓이고, 빼면 사라진다', () async {
    final repository = SampleNeighborRepository(seed: false);

    await repository.add(authorId: 'a', name: '가');
    await repository.add(authorId: 'b', name: '나');
    expect((await repository.watch().first).map((n) => n.name), ['가', '나']);

    await repository.remove('a');
    expect((await repository.watch().first).map((n) => n.name), ['나']);
  });

  test('나를 이웃으로 추가해 둔 사람을 추가하면 서로이웃이 된다', () async {
    final repository = SampleNeighborRepository(seed: false);

    await repository.add(authorId: 'sample-user-J', name: 'J');
    await repository.add(authorId: 'sample-user-태', name: '태');

    expect(await status(repository, 'sample-user-J'), NeighborStatus.mutual);
    expect(await status(repository, 'sample-user-태'), NeighborStatus.neighbor);
    expect((await repository.watch().first).map((n) => n.mutual), [
      true,
      false,
    ]);
  });

  test('추가하지 않은 사람은 이웃이 아니고, 나는 나다', () async {
    final repository = SampleNeighborRepository(seed: false);

    expect(await status(repository, 'someone'), NeighborStatus.none);
    expect(await status(repository, myAuthorId), NeighborStatus.me);
  });

  test('나 자신은 이웃으로 추가할 수 없다', () async {
    final repository = SampleNeighborRepository(seed: false);

    await repository.add(authorId: myAuthorId, name: '나');

    expect(await repository.watch().first, isEmpty);
  });

  test('같은 사람을 두 번 추가해도 한 번만 들어간다', () async {
    final repository = SampleNeighborRepository(seed: false);

    await repository.add(authorId: 'a', name: '가');
    await repository.add(authorId: 'a', name: '가');

    expect(await repository.watch().first, hasLength(1));
  });

  test('관계가 바뀔 때마다 지켜보는 쪽에 알린다', () async {
    final repository = SampleNeighborRepository(seed: false);
    final seen = <NeighborStatus>[];
    final subscription = repository.watchStatus('a').listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    await repository.add(authorId: 'a', name: '가');
    await repository.remove('a');

    expect(seen, [
      NeighborStatus.none,
      NeighborStatus.neighbor,
      NeighborStatus.none,
    ]);
  });

  test('예시로 시작하면 서로이웃인 수가 이웃으로 들어 있다', () async {
    final repository = SampleNeighborRepository();

    expect(await repository.watch().first, [
      const Neighbor(authorId: 'sample-user-수', name: '수', mutual: true),
    ]);
  });
}
