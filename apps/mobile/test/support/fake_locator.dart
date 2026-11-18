import 'dart:async';

import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/failures/locate_failure.dart';
import 'package:monoon/domain/repositories/place_locator.dart';

/// 기기의 위치 없이 앱을 확인할 때 쓰는 가짜 위치 확인 장치.
class FakeLocator implements PlaceLocator {
  FakeLocator({this.place = samplePlace, this.problem});

  /// 내가 있다고 알려줄 곳.
  MyPlace place;

  /// 값이 있으면 위치를 확인할 때 이 이유로 실패한다.
  LocateProblem? problem;

  /// 값이 있으면 이것이 끝날 때까지 위치 확인이 끝나지 않는다.
  Completer<void>? gate;

  /// 위치를 확인한 횟수.
  int located = 0;

  /// 위치를 확인할 때마다, 권한을 물어도 된다고 했는지.
  final List<bool> asked = [];

  /// 권한을 물어도 된다고 한 확인이 시작될 때 부른다.
  /// 권한을 묻는 창이 떴다가 닫히는 상황을 만들 때 쓴다.
  void Function()? onAsk;

  /// 설정 화면을 열어 달라고 한 이유들.
  final List<LocateProblem> openedSettings = [];

  @override
  Future<MyPlace> locate({bool askPermission = true}) async {
    located++;
    asked.add(askPermission);
    if (askPermission) onAsk?.call();
    await gate?.future;
    final problem = this.problem;
    if (problem != null) throw LocateException(problem);
    return place;
  }

  @override
  Future<void> openSettings(LocateProblem problem) async =>
      openedSettings.add(problem);
}
