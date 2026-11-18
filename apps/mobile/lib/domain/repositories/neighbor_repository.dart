import 'package:monoon/domain/entities/neighbor.dart';

/// 내 이웃을 들고 있다.
///
/// 이웃으로 추가하면 그 사람의 영상이 이웃 탭에 모이고, 내 지난 영상의 칸 위치가 그 사람에게 보인다.
/// 위치를 누구에게 보여줄지는 서버가 지킨다(`docs/architecture/server.md`).
abstract class NeighborRepository {
  /// 내가 추가한 이웃. 먼저 추가한 사람이 앞에 온다.
  /// 지켜보기 시작하면 지금 값을 먼저 내고, 바뀔 때마다 새 값을 낸다.
  Stream<List<Neighbor>> watch();

  /// [authorId]와 나의 관계. 지켜보기 시작하면 지금 값을 먼저 내고, 바뀔 때마다 새 값을 낸다.
  Stream<NeighborStatus> watchStatus(String authorId);

  /// [authorId]를 이웃으로 추가한다. 상대의 수락은 필요 없다.
  Future<void> add({required String authorId, required String name});

  /// [authorId]를 이웃에서 뺀다.
  Future<void> remove(String authorId);
}
