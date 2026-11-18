import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/posting/screens/record_page.dart';

import '../../../support/fake_recorder.dart';
import '../../../support/test_app.dart';

/// 찍기 화면이 닫히면서 돌려준 값을 담는다.
class _Result {
  bool closed = false;
  RecordedVideo? video;
}

/// 버튼을 눌러 찍기 화면을 열고, 닫힐 때 돌려준 값을 [_Result]에 담는다.
Future<_Result> _open(
  WidgetTester tester,
  FakeRecorder recorder, {
  bool reduceMotion = false,
}) async {
  final result = _Result();
  await pumpScreen(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              result.video = await Navigator.of(context).push<RecordedVideo>(
                MaterialPageRoute(
                  builder: (_) => RecordPage(
                    recorderFactory: () => recorder,
                    cellName: '성수역',
                  ),
                ),
              );
              result.closed = true;
            },
            child: const Text('열기'),
          ),
        ),
      ),
    ),
    reduceMotion: reduceMotion,
  );
  await tester.tap(find.text('열기'));
  await settle(tester);
  return result;
}

Future<void> _tapShutter(WidgetTester tester, {required bool recording}) async {
  await tester.tap(find.bySemanticsLabel(recording ? '녹화 멈추기' : '녹화 시작'));
  // 누른 뒤 첫 화면 갱신에서 녹화 시계가 흐르기 시작한다.
  await tester.pump();
  await tester.pump();
}

void main() {
  group('찍을 준비', () {
    testWidgets('카메라가 켜지면 찍는 방법과 올라갈 칸을 보여준다', (tester) async {
      final recorder = FakeRecorder();
      await _open(tester, recorder);

      expect(recorder.initialized, 1);
      expect(find.byKey(const Key('fake-camera')), findsOneWidget);
      expect(find.text('눌러서 찍기 · 최대 5초'), findsOneWidget);
      expect(find.text('성수역 칸에 올라가요'), findsOneWidget);
    });

    testWidgets('닫기를 누르면 영상 없이 닫히고 카메라를 끈다', (tester) async {
      final recorder = FakeRecorder();
      final result = await _open(tester, recorder);

      await tester.tap(find.byTooltip('닫기'));
      await settle(tester);

      expect(result.closed, isTrue);
      expect(result.video, isNull);
      expect(recorder.disposed, isTrue);
    });
  });

  group('녹화', () {
    testWidgets('셔터를 누르면 녹화가 시작되고 지난 시간을 보여준다', (tester) async {
      final recorder = FakeRecorder();
      await _open(tester, recorder);

      await _tapShutter(tester, recording: false);
      expect(recorder.started, isTrue);

      await tester.pump(const Duration(seconds: 2));
      expect(find.text('2.0초 / 5초'), findsOneWidget);
    });

    testWidgets('5초가 되면 저절로 끝나고 5초짜리 영상을 돌려준다', (tester) async {
      final recorder = FakeRecorder();
      final result = await _open(tester, recorder);

      await _tapShutter(tester, recording: false);
      await tester.pump(const Duration(milliseconds: 5100));
      await settle(tester);

      expect(recorder.stopped, isTrue);
      expect(result.closed, isTrue);
      expect(result.video!.path, '/fake/video.mp4');
      expect(result.video!.length, const Duration(seconds: 5));
    });

    testWidgets('도중에 다시 누르면 멈추고 그때까지의 길이를 돌려준다', (tester) async {
      final recorder = FakeRecorder();
      final result = await _open(tester, recorder);

      await _tapShutter(tester, recording: false);
      await tester.pump(const Duration(seconds: 3));
      await _tapShutter(tester, recording: true);
      await settle(tester);

      expect(result.closed, isTrue);
      expect(result.video!.length.inMilliseconds, closeTo(3000, 50));
    });

    testWidgets('1초가 되기 전에 다시 누르면 멈추지 않고 이유를 알려준다', (tester) async {
      final recorder = FakeRecorder();
      final result = await _open(tester, recorder);

      await _tapShutter(tester, recording: false);
      await tester.pump(const Duration(milliseconds: 400));
      await _tapShutter(tester, recording: true);

      expect(find.text('1초 이상 찍어야 해요'), findsOneWidget);
      expect(recorder.stopped, isFalse);
      expect(result.closed, isFalse);

      // 1초가 지나면 다시 지난 시간을 보여주고, 그때는 멈출 수 있다.
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('1초 이상 찍어야 해요'), findsNothing);
      await _tapShutter(tester, recording: true);
      await settle(tester);
      expect(result.closed, isTrue);
    });

    testWidgets('기기에서 움직임 줄이기를 켜도 5초를 다 찍을 수 있다', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final recorder = FakeRecorder();
      final result = await _open(tester, recorder, reduceMotion: true);

      await _tapShutter(tester, recording: false);
      await tester.pump(const Duration(seconds: 2));

      // 시간이 짧아지면 여기서 이미 끝나 있다.
      expect(result.closed, isFalse);
      expect(find.text('2.0초 / 5초'), findsOneWidget);
    });

    testWidgets('셔터는 화면 낭독으로 누를 수 있고, 녹화 중인지 알려준다', (tester) async {
      final handle = tester.ensureSemantics();
      final recorder = FakeRecorder();
      await _open(tester, recorder);

      tester.semantics.tap(find.semantics.byLabel('녹화 시작'));
      await tester.pump();

      expect(recorder.started, isTrue);
      expect(find.bySemanticsLabel('녹화 멈추기'), findsOneWidget);

      handle.dispose();
    });
  });

  group('영상을 저장하는 동안', () {
    testWidgets('저장이 끝나기 전에 화면을 닫으면, 저장이 끝나도 아래 화면까지 닫지 않는다', (tester) async {
      final recorder = FakeRecorder()..stopGate = Completer<void>();
      final result = await _open(tester, recorder);

      await _tapShutter(tester, recording: false);
      await tester.pump(const Duration(seconds: 2));
      await _tapShutter(tester, recording: true);
      expect(find.text('영상을 저장하는 중이에요'), findsOneWidget);

      // 저장을 기다리는 사이에 닫는다. 닫히는 움직임이 아직 끝나지 않았다.
      await tester.tap(find.byTooltip('닫기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // 그 사이에 저장이 끝난다.
      recorder.stopGate!.complete();
      await settle(tester);

      // 찍기 화면만 닫히고, 그 아래 화면은 그대로 있어야 한다.
      expect(tester.takeException(), isNull);
      expect(find.text('열기'), findsOneWidget);
      expect(result.closed, isTrue);
      expect(result.video, isNull);
    });

    testWidgets('저장이 끝나면 찍은 영상을 돌려주며 닫힌다', (tester) async {
      final recorder = FakeRecorder()..stopGate = Completer<void>();
      final result = await _open(tester, recorder);

      await _tapShutter(tester, recording: false);
      await tester.pump(const Duration(seconds: 2));
      await _tapShutter(tester, recording: true);
      expect(result.closed, isFalse);

      recorder.stopGate!.complete();
      await settle(tester);

      expect(result.closed, isTrue);
      expect(result.video, isNotNull);
    });
  });

  group('카메라 전환', () {
    testWidgets('카메라가 두 개 이상이면 전환할 수 있다', (tester) async {
      final recorder = FakeRecorder(cameras: 2);
      await _open(tester, recorder);

      await tester.tap(find.byTooltip('카메라 전환'));
      await tester.pump();

      expect(recorder.switched, 1);
      expect(find.text('눌러서 찍기 · 최대 5초'), findsOneWidget);
    });

    testWidgets('카메라가 하나뿐이면 전환 버튼이 없다', (tester) async {
      await _open(tester, FakeRecorder(cameras: 1));

      expect(find.byTooltip('카메라 전환'), findsNothing);
    });

    testWidgets('녹화하는 동안에는 전환 버튼이 없다', (tester) async {
      final recorder = FakeRecorder();
      await _open(tester, recorder);

      await _tapShutter(tester, recording: false);

      expect(find.byTooltip('카메라 전환'), findsNothing);
    });
  });

  group('찍을 수 없을 때', () {
    testWidgets('권한을 허용하지 않았으면 설정에서 허용하라고 안내한다', (tester) async {
      await _open(
        tester,
        FakeRecorder(problem: RecorderProblem.permissionDenied),
      );

      expect(find.text('카메라와 마이크를 쓸 수 없어요'), findsOneWidget);
      expect(find.textContaining('설정에서'), findsOneWidget);
      expect(find.bySemanticsLabel('녹화 시작'), findsNothing);
    });

    testWidgets('다시 시도를 눌러 권한을 허용한 뒤 이어서 찍을 수 있다', (tester) async {
      final recorder = FakeRecorder(problem: RecorderProblem.permissionDenied);
      await _open(tester, recorder);

      // 설정에서 권한을 허용하고 돌아왔다.
      recorder.problem = null;
      await tester.tap(find.text('다시 시도'));
      await tester.pump();
      await tester.pump();

      expect(recorder.initialized, 2);
      expect(find.text('눌러서 찍기 · 최대 5초'), findsOneWidget);
    });

    testWidgets('카메라가 없으면 그렇다고 알려주고 다시 시도는 권하지 않는다', (tester) async {
      await _open(tester, FakeRecorder(problem: RecorderProblem.noCamera));

      expect(find.text('쓸 수 있는 카메라가 없어요'), findsOneWidget);
      expect(find.text('다시 시도'), findsNothing);
    });

    testWidgets('카메라를 켜지 못했으면 다시 시도할 수 있다', (tester) async {
      await _open(tester, FakeRecorder(problem: RecorderProblem.failed));

      expect(find.text('카메라를 켜지 못했어요'), findsOneWidget);
      expect(find.text('다시 시도'), findsOneWidget);
    });

    testWidgets('찍을 수 없어도 닫을 수는 있다', (tester) async {
      final result = await _open(
        tester,
        FakeRecorder(problem: RecorderProblem.noCamera),
      );

      await tester.tap(find.byTooltip('닫기'));
      await settle(tester);

      expect(result.closed, isTrue);
    });
  });
}
