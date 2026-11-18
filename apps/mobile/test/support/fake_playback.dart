import 'dart:async';

import 'package:flutter/material.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';

/// 영상 재생 장치 없이 영상 화면을 확인할 때 쓰는 가짜 재생 장치.
class FakePlayback implements VideoPlayback {
  FakePlayback(
    this.filePath, {
    required this.length,
    required this.fails,
    this.gate,
  });

  final String filePath;

  /// 준비가 끝났을 때 알려줄 영상의 실제 길이.
  final Duration length;

  /// 참이면 준비하다가 실패한다.
  final bool fails;

  /// 값이 있으면 이것이 끝날 때까지 준비가 끝나지 않는다.
  final Completer<void>? gate;

  bool prepared = false;
  bool disposed = false;

  /// 처음부터 재생한 횟수.
  int played = 0;

  /// 지금 멈춰 있는지. 멈춘 곳부터 이어서 재생하면 다시 거짓이 된다.
  bool paused = false;

  /// 멈춘 횟수.
  int pauses = 0;

  @override
  Future<Duration> prepare() async {
    await gate?.future;
    if (fails) throw const VideoPlaybackException();
    prepared = true;
    return length;
  }

  @override
  Widget buildView(BuildContext context) =>
      ColoredBox(key: Key('fake-playback-$filePath'), color: Colors.teal);

  /// 실제 재생 장치처럼 처음 장면으로 옮기기를 기다린 뒤에 재생한다.
  /// 그래서 이 호출 바로 뒤에 [pause]를 불러도, 재생이 그보다 늦게 시작된다.
  @override
  Future<void> playFromStart() async {
    played++;
    await Future<void>.value();
    if (disposed) return;
    paused = false;
  }

  @override
  Future<void> pause() async {
    pauses++;
    paused = true;
  }

  @override
  Future<void> resume() async => paused = false;

  @override
  Future<void> dispose() async => disposed = true;
}

/// 만든 가짜 재생 장치를 모아 두는 곳. `call`을 재생 장치를 만드는 함수로 넘긴다.
class FakePlaybacks {
  /// 이제부터 만드는 재생 장치가 알려줄 영상의 실제 길이.
  Duration length = const Duration(seconds: 3);

  /// 참이면 이제부터 만드는 재생 장치가 준비하다가 실패한다.
  bool fails = false;

  /// 값이 있으면 이제부터 만드는 재생 장치는 이것이 끝날 때까지 준비가 끝나지 않는다.
  Completer<void>? gate;

  /// 만든 순서대로 모은 재생 장치.
  final List<FakePlayback> created = [];

  /// 아직 끄지 않은 재생 장치.
  List<FakePlayback> get open => [
    for (final playback in created)
      if (!playback.disposed) playback,
  ];

  VideoPlayback call(String filePath) {
    final playback = FakePlayback(
      filePath,
      length: length,
      fails: fails,
      gate: gate,
    );
    created.add(playback);
    return playback;
  }
}
