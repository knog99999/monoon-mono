import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/failures/locate_failure.dart';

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
