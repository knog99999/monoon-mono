import 'package:flutter/widgets.dart';

/// 영상의 가장 긴 길이. 규칙의 정본은 `docs/function-spec/posting.md`다.
const Duration maxVideoLength = Duration(seconds: 5);

/// 영상의 가장 짧은 길이.
const Duration minVideoLength = Duration(seconds: 1);

/// 방금 찍은 영상.
@immutable
class RecordedVideo {
  const RecordedVideo({required this.path, required this.length});

  /// 기기에 저장된 영상 파일의 경로.
  final String path;
  final Duration length;
}

/// 영상을 찍을 수 없는 이유.
enum RecorderProblem {
  /// 카메라나 마이크 권한을 허용하지 않았다.
  permissionDenied,

  /// 쓸 수 있는 카메라가 없다.
  noCamera,

  /// 그 밖의 이유로 카메라를 켜지 못했다.
  failed,
}

class RecorderException implements Exception {
  const RecorderException(this.problem);

  final RecorderProblem problem;

  @override
  String toString() => 'RecorderException($problem)';
}

/// 영상을 찍는 장치.
///
/// 실제 카메라는 [CameraVideoRecorder]가 맡는다. 화면이 카메라에 직접 기대지 않게 해서,
/// 카메라가 없는 곳(테스트)에서도 찍기 화면의 동작을 확인할 수 있게 한다.
abstract class VideoRecorder {
  /// 카메라를 켠다. 찍을 수 없으면 [RecorderException]을 던진다.
  Future<void> initialize();

  /// 전면과 후면처럼 바꿀 카메라가 있는지.
  bool get canSwitchCamera;

  Future<void> switchCamera();

  /// 카메라에 비치는 장면. 화면을 가득 채운다.
  Widget buildPreview(BuildContext context);

  Future<void> start();

  /// 녹화를 멈추고 저장된 영상 파일의 경로를 돌려준다.
  Future<String> stop();

  Future<void> dispose();
}

typedef VideoRecorderFactory = VideoRecorder Function();
