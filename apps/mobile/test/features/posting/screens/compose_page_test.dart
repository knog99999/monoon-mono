import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/posting/screens/compose_page.dart';

import '../../../support/fake_recorder.dart';
import '../../../support/test_app.dart';

const _video = RecordedVideo(
  path: '/fake/video.mp4',
  length: Duration(milliseconds: 3200),
);

/// 설명 쓰는 화면이 닫히면서 돌려준 값을 담는다.
class _Result {
  bool closed = false;
  String? caption;
}

Future<_Result> _open(WidgetTester tester) async {
  final result = _Result();
  await pumpScreen(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              result.caption = await Navigator.of(context).push<String>(
                MaterialPageRoute(
                  builder: (_) => const ComposePage(
                    video: _video,
                    cellName: '성수역',
                    previewBuilder: fakeVideoPreview,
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
  );
  await tester.tap(find.text('열기'));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets('찍은 영상과 길이, 올라갈 칸, 지도에 보이는 기간을 보여준다', (tester) async {
    await _open(tester);

    expect(find.byKey(const Key('fake-video')), findsOneWidget);
    expect(find.text('3.2초'), findsOneWidget);
    expect(find.text('성수역 칸'), findsOneWidget);
    expect(find.text('찍은 위치로 자동'), findsOneWidget);
    expect(find.text('지도에 24시간 동안 보여요'), findsOneWidget);
  });

  testWidgets('설명을 쓰면 글자 수를 보여준다', (tester) async {
    await _open(tester);
    expect(find.text('0 / 100'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '노을 지금 미쳤어요');
    await tester.pump();

    expect(find.text('10 / 100'), findsOneWidget);
  });

  testWidgets('설명은 100자를 넘길 수 없다', (tester) async {
    await _open(tester);

    await tester.enterText(find.byType(TextField), '가' * 130);
    await tester.pump();

    expect(find.text('100 / 100'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      hasLength(100),
    );
  });

  testWidgets('올리기를 누르면 쓴 설명을 돌려주며 닫힌다', (tester) async {
    final result = await _open(tester);

    await tester.enterText(find.byType(TextField), '  노을 지금 미쳤어요  ');
    await tester.tap(find.text('올리기'));
    await tester.pumpAndSettle();

    expect(result.closed, isTrue);
    // 앞뒤의 빈칸은 뺀다.
    expect(result.caption, '노을 지금 미쳤어요');
  });

  testWidgets('설명 없이도 올릴 수 있다', (tester) async {
    final result = await _open(tester);

    await tester.tap(find.text('올리기'));
    await tester.pumpAndSettle();

    expect(result.closed, isTrue);
    expect(result.caption, '');
  });

  testWidgets('다시 찍기를 누르면 올리지 않고 닫힌다', (tester) async {
    final result = await _open(tester);

    await tester.enterText(find.byType(TextField), '쓰다 만 설명');
    await tester.tap(find.byTooltip('다시 찍기'));
    await tester.pumpAndSettle();

    expect(result.closed, isTrue);
    expect(result.caption, isNull);
  });
}
