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
