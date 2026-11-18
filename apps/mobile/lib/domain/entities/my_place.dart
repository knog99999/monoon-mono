import 'package:meta/meta.dart';

/// 내가 지금 있는 곳. 칸과 동 이름까지만 담는다.
///
/// 정확한 좌표는 일부러 담지 않는다. 좌표는 칸을 알아내는 곳에서만 쓰고 버린다.
/// 규칙의 정본은 `docs/domain/concepts.md`와 `docs/function-spec/map.md`다.
@immutable
class MyPlace {
  const MyPlace({
    required this.cellId,
    required this.cellName,
    required this.areaName,
  });

  /// 내가 있는 칸을 구분하는 값.
  final String cellId;

  /// 내가 있는 칸의 이름.
  final String cellName;

  /// 내가 있는 곳의 동 이름.
  final String areaName;

  @override
  bool operator ==(Object other) =>
      other is MyPlace &&
      other.cellId == cellId &&
      other.cellName == cellName &&
      other.areaName == areaName;

  @override
  int get hashCode => Object.hash(cellId, cellName, areaName);
}
