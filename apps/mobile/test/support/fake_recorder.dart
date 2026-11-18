import 'dart:async';

import 'package:flutter/material.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';

/// 카메라 없이 찍기 화면을 확인할 때 쓰는 가짜 장치.
class FakeRecorder implements VideoRecorder {
  FakeRecorder({this.problem, this.cameras = 2});

  /// 값이 있으면 카메라를 켤 때 이 이유로 실패한다.
  RecorderProblem? problem;

  /// 기기에 달린 카메라 수.
  int cameras;

  int initialized = 0;
  int switched = 0;
  bool started = false;
  bool stopped = false;
  bool disposed = false;

  @override
  Future<void> initialize() async {
    initialized++;
    if (problem != null) throw RecorderException(problem!);
  }

  @override
  bool get canSwitchCamera => cameras > 1;

  @override
  Future<void> switchCamera() async => switched++;

  @override
  Widget buildPreview(BuildContext context) =>
      const ColoredBox(key: Key('fake-camera'), color: Color(0xFF123456));

  @override
  Future<void> start() async => started = true;

  /// 값이 있으면 녹화를 멈출 때 이것이 끝날 때까지 기다린다.
  /// 영상을 저장하는 데 시간이 걸리는 상황을 만들 때 쓴다.
  Completer<void>? stopGate;

  @override
  Future<String> stop() async {
    stopped = true;
    await stopGate?.future;
    return '/fake/video.mp4';
  }

  @override
  Future<void> dispose() async => disposed = true;
}

/// 영상 재생 장치 없이 찍은 영상의 자리를 채우는 위젯.
Widget fakeVideoPreview(BuildContext context, RecordedVideo video) =>
    const ColoredBox(key: Key('fake-video'), color: Color(0xFF654321));
