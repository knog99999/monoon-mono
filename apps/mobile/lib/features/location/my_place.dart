import 'package:flutter/foundation.dart';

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

/// 내 위치를 알 수 없는 이유.
enum LocateProblem {
  /// 기기의 위치 서비스가 꺼져 있다.
  serviceOff,

  /// 위치 권한을 허용하지 않았다. 다시 물어볼 수 있다.
  permissionDenied,

  /// 위치 권한을 허용하지 않았고, 다시 물어볼 수 없다. 설정에서 바꿔야 한다.
  permissionBlocked,

  /// 그 밖의 이유로 위치를 찾지 못했다.
  failed,
}

/// 내 위치를 알아내지 못했다.
class LocateException implements Exception {
  const LocateException(this.problem);

  final LocateProblem problem;

  @override
  String toString() => 'LocateException($problem)';
}

/// 내가 지금 있는 칸을 알아낸다.
abstract class PlaceLocator {
  /// 내가 있는 곳을 알아낸다.
  ///
  /// [askPermission]이 참이면 위치 권한이 없을 때 사용자에게 묻는다.
  /// 거짓이면 묻지 않고, 권한이 없으면 그대로 실패한다.
  ///
  /// 알아내지 못하면 [LocateException]을 던진다.
  Future<MyPlace> locate({bool askPermission = true});

  /// [problem]을 풀 수 있는 기기의 설정 화면을 연다.
  Future<void> openSettings(LocateProblem problem);
}
