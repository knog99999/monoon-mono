import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/posting/screens/compose_page.dart';

import '../../../support/test_app.dart';

const _video = RecordedVideo(
  path: '/fake/video.mp4',
  length: Duration(milliseconds: 3200),
);

/// 설명 쓰는 화면이 닫히면서 돌려준 값을 담는다.
class _Result {
  bool closed = false;
  Composed? composed;

  String? get caption => composed?.caption;
  PlaceTag? get place => composed?.place;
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
              result.composed = await Navigator.of(context).push<Composed>(
                MaterialPageRoute(
                  builder: (_) => const ComposePage(
                    video: _video,
                    cellId: 'cell',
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

  group('장소 태그', () {
    Future<void> openPicker(WidgetTester tester) async {
      await tester.tap(find.text('장소 추가'));
      await tester.pumpAndSettle();
    }

    testWidgets('장소 추가를 누르면 둘레의 가게가 나오고, 고르면 설명 아래에 붙어 함께 올라간다', (
      tester,
    ) async {
      final result = await _open(tester);

      await openPicker(tester);
      expect(find.text('모퉁이 카페'), findsOneWidget);
      await tester.tap(find.text('골목 빵집'));
      await tester.pumpAndSettle();

      expect(find.text('장소 추가'), findsNothing);
      expect(find.textContaining('골목 빵집'), findsOneWidget);

      await tester.tap(find.text('올리기'));
      await tester.pumpAndSettle();
      expect(result.place?.name, '골목 빵집');
      expect(result.place?.category, '빵/도넛');
      expect(result.place?.cellId, 'cell');
    });

    testWidgets('붙인 장소는 빼고 올릴 수 있다', (tester) async {
      final result = await _open(tester);
      await openPicker(tester);
      await tester.tap(find.text('골목 빵집'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('장소 빼기'));
      await tester.pump();
      expect(find.text('장소 추가'), findsOneWidget);

      await tester.tap(find.text('올리기'));
      await tester.pumpAndSettle();
      expect(result.closed, isTrue);
      expect(result.place, isNull);
    });

    testWidgets('장소를 고르지 않고 닫으면 붙여 둔 장소가 그대로 남는다', (tester) async {
      await _open(tester);
      await openPicker(tester);
      await tester.tap(find.text('골목 빵집'));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('골목 빵집'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('닫기'));
      await tester.pumpAndSettle();

      expect(find.textContaining('골목 빵집'), findsOneWidget);
    });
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
