import 'dart:async';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/posting/recorder/camera_video_recorder.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';

/// 실제 카메라 대신 끼우는 가짜 카메라. 카메라가 켜지는 데 걸리는 시간을 조절할 수 있다.
class _FakeCameraPlatform extends CameraPlatform {
  _FakeCameraPlatform({this.cameras = 1});

  /// 기기에 달린 카메라 수.
  final int cameras;

  /// 이것을 끝내기 전까지 카메라가 켜지지 않는다.
  Completer<void> gate = Completer<void>()..complete();

  int _nextId = 0;
  final List<int> created = [];
  final List<int> disposed = [];
  final _initialized = StreamController<CameraInitializedEvent>.broadcast();

  // 카메라는 첫 오류를 기다리므로, 끝나지 않는 흐름을 돌려줘야 한다.
  final _errors = StreamController<CameraErrorEvent>.broadcast();

  /// 켜졌지만 아직 꺼지지 않은 카메라.
  List<int> get open => created.where((id) => !disposed.contains(id)).toList();

  @override
  Future<List<CameraDescription>> availableCameras() async => [
    for (var i = 0; i < cameras; i++)
      CameraDescription(
        name: 'camera-$i',
        lensDirection: i == 0
            ? CameraLensDirection.back
            : CameraLensDirection.front,
        sensorOrientation: 90,
      ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async {
    final id = ++_nextId;
    created.add(id);
    return id;
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      _initialized.stream.where((event) => event.cameraId == cameraId);

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) => _errors.stream;

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) =>
      const Stream.empty();

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {
    await gate.future;
    _initialized.add(
      CameraInitializedEvent(
        cameraId,
        1280,
        720,
        ExposureMode.auto,
        true,
        FocusMode.auto,
        true,
      ),
    );
  }

  @override
  Future<void> lockCaptureOrientation(
    int cameraId,
    DeviceOrientation orientation,
  ) async {}

  @override
  Future<void> prepareForVideoRecording() async {}

  @override
  Future<void> dispose(int cameraId) async => disposed.add(cameraId);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeCameraPlatform platform;

  void usePlatform(_FakeCameraPlatform fake) {
    platform = fake;
    CameraPlatform.instance = fake;
  }

  test('카메라를 켰다가 끄면 카메라가 꺼진다', () async {
    usePlatform(_FakeCameraPlatform());
    final recorder = CameraVideoRecorder();

    await recorder.initialize();
    expect(platform.open, hasLength(1));

    await recorder.dispose();
    await pumpEventQueue();

    expect(platform.open, isEmpty);
  });

  test('카메라가 켜지는 도중에 꺼도, 켜지고 나서 꺼진다', () async {
    usePlatform(_FakeCameraPlatform()..gate = Completer<void>());
    final recorder = CameraVideoRecorder();

    // 카메라를 켜기 시작했지만 아직 다 켜지지 않았다.
    final initializing = recorder.initialize();
    await pumpEventQueue();
    expect(platform.created, hasLength(1));

    // 그 사이에 찍기 화면을 닫았다.
    await recorder.dispose();

    // 뒤늦게 카메라가 켜진다.
    platform.gate.complete();
    await initializing;
    await pumpEventQueue();

    expect(platform.open, isEmpty, reason: '켜진 채로 남은 카메라가 있다');
  });

  test('카메라를 바꾸는 도중에 꺼도, 새 카메라가 켜진 채로 남지 않는다', () async {
    usePlatform(_FakeCameraPlatform(cameras: 2));
    final recorder = CameraVideoRecorder();
    await recorder.initialize();

    // 카메라를 바꾸기 시작했지만 새 카메라가 아직 다 켜지지 않았다.
    platform.gate = Completer<void>();
    final switching = recorder.switchCamera();
    await pumpEventQueue();
    expect(platform.created, hasLength(2));

    await recorder.dispose();

    platform.gate.complete();
    await switching;
    await pumpEventQueue();

    expect(platform.open, isEmpty, reason: '켜진 채로 남은 카메라가 있다');
  });

  test('카메라를 바꾸면 이전 카메라는 꺼진다', () async {
    usePlatform(_FakeCameraPlatform(cameras: 2));
    final recorder = CameraVideoRecorder();
    await recorder.initialize();

    await recorder.switchCamera();
    await pumpEventQueue();

    expect(platform.open, hasLength(1));
    expect(platform.open.single, platform.created.last);

    await recorder.dispose();
  });

  test('카메라가 없으면 그 이유를 알려준다', () async {
    usePlatform(_FakeCameraPlatform(cameras: 0));
    final recorder = CameraVideoRecorder();

    await expectLater(
      recorder.initialize(),
      throwsA(
        isA<RecorderException>().having(
          (error) => error.problem,
          'problem',
          RecorderProblem.noCamera,
        ),
      ),
    );
  });
}
