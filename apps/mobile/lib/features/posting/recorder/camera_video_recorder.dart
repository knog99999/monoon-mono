import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';

/// 기기의 카메라로 영상을 찍는다. 소리도 함께 녹음한다.
class CameraVideoRecorder implements VideoRecorder {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _index = 0;

  /// 찍기 화면이 닫혀 더는 카메라를 쓰지 않는다.
  bool _disposed = false;

  @override
  Future<void> initialize() async {
    if (_disposed) return;
    try {
      _cameras = await availableCameras();
    } on Exception {
      throw const RecorderException(RecorderProblem.failed);
    }
    if (_disposed) return;
    if (_cameras.isEmpty) {
      throw const RecorderException(RecorderProblem.noCamera);
    }

    // 동네를 찍는 앱이라 후면 카메라로 시작한다.
    final back = _cameras.indexWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
    );
    _index = back >= 0 ? back : 0;
    await _open();
  }

  Future<void> _open() async {
    final controller = CameraController(
      _cameras[_index],
      ResolutionPreset.high,
      enableAudio: true,
    );
    try {
      await controller.initialize();
      // 앱이 세로로 고정이라 영상도 세로로 찍는다.
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      await controller.prepareForVideoRecording();
    } on CameraException catch (error) {
      await controller.dispose();
      final denied =
          error.code.contains('AccessDenied') ||
          error.code.contains('AccessRestricted');
      throw RecorderException(
        denied ? RecorderProblem.permissionDenied : RecorderProblem.failed,
      );
    } on Exception {
      await controller.dispose();
      throw const RecorderException(RecorderProblem.failed);
    }

    // 카메라가 켜지는 사이에 찍기 화면이 닫혔으면, 방금 켠 카메라를 바로 끈다.
    // 그러지 않으면 아무도 끄지 않는 카메라가 켜진 채로 남는다.
    if (_disposed) {
      await controller.dispose();
      return;
    }

    final previous = _controller;
    _controller = controller;
    await previous?.dispose();
  }

  @override
  bool get canSwitchCamera => _cameras.length > 1;

  @override
  Future<void> switchCamera() async {
    if (_disposed || !canSwitchCamera) return;
    _index = (_index + 1) % _cameras.length;
    await _open();
  }

  @override
  Widget buildPreview(BuildContext context) {
    final controller = _controller;
    final size = controller?.value.previewSize;
    if (controller == null || size == null) return const SizedBox.expand();

    // 카메라가 알려주는 크기는 가로로 눕힌 기준이라 가로와 세로를 바꿔 쓴다.
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  @override
  Future<void> start() async {
    try {
      await _controller!.startVideoRecording();
    } on CameraException {
      throw const RecorderException(RecorderProblem.failed);
    }
  }

  @override
  Future<String> stop() async {
    try {
      final file = await _controller!.stopVideoRecording();
      return file.path;
    } on CameraException {
      throw const RecorderException(RecorderProblem.failed);
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
