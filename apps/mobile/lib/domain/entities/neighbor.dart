import 'package:meta/meta.dart';

/// 내가 이웃으로 추가한 사람.
///
/// 관계의 정의는 `docs/domain/concepts.md`의 "이웃 관계"에 있다.
@immutable
class Neighbor {
  const Neighbor({
    required this.authorId,
    required this.name,
    required this.mutual,
  });

  final String authorId;

  /// 닉네임.
  final String name;

  /// 그 사람도 나를 이웃으로 추가해 서로이웃인지.
  final bool mutual;

  @override
  bool operator ==(Object other) =>
      other is Neighbor &&
      other.authorId == authorId &&
      other.name == name &&
      other.mutual == mutual;

  @override
  int get hashCode => Object.hash(authorId, name, mutual);
}

/// 한 사람과 나의 관계.
enum NeighborStatus {
  /// 나 자신이다.
  me,

  /// 이웃으로 추가하지 않았다.
  none,

  /// 내가 이웃으로 추가했다.
  neighbor,

  /// 서로 이웃으로 추가했다.
  mutual,
}
