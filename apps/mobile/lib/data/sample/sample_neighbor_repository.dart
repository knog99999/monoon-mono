import 'dart:async';

import 'package:monoon/core/utils/watch_stream.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/domain/entities/neighbor.dart';
import 'package:monoon/domain/repositories/neighbor_repository.dart';

/// 나를 이웃으로 추가해 둔 예시 사용자. 이 사람들을 추가하면 서로이웃이 된다.
const _followingMe = {'sample-user-수', 'sample-user-J', 'sample-user-민'};

/// 내 이웃을 앱을 실행하는 동안만 기억한다. 서버를 붙이기 전까지 쓴다.
class SampleNeighborRepository implements NeighborRepository {
  /// [seed]가 참이면 예시 사용자 '수'를 이웃으로 추가한 채 시작한다.
  /// 이웃 탭이 처음부터 비어 있지 않게 하려는 것이고, 테스트에서는 끈다.
  SampleNeighborRepository({bool seed = true}) {
    if (seed) _added['sample-user-수'] = '수';
  }

  /// 내가 추가한 이웃. 추가한 순서를 지킨다.
  final Map<String, String> _added = {};
  final _changes = StreamController<void>.broadcast(sync: true);

  @override
  Stream<List<Neighbor>> watch() => watchWithCurrent(
    () => [
      for (final MapEntry(key: id, value: name) in _added.entries)
        Neighbor(authorId: id, name: name, mutual: _followingMe.contains(id)),
    ],
    _changes.stream,
  );

  @override
  Stream<NeighborStatus> watchStatus(String authorId) =>
      watchWithCurrent(() => _statusOf(authorId), _changes.stream);

  NeighborStatus _statusOf(String authorId) {
    if (authorId == myAuthorId) return NeighborStatus.me;
    if (!_added.containsKey(authorId)) return NeighborStatus.none;
    return _followingMe.contains(authorId)
        ? NeighborStatus.mutual
        : NeighborStatus.neighbor;
  }

  @override
  Future<void> add({required String authorId, required String name}) async {
    if (authorId == myAuthorId || _added.containsKey(authorId)) return;
    _added[authorId] = name;
    _changes.add(null);
  }

  @override
  Future<void> remove(String authorId) async {
    if (_added.remove(authorId) != null) _changes.add(null);
  }
}
