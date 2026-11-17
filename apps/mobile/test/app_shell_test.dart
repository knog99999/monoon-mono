import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/app.dart';
import 'package:monoon/features/map/map_page.dart';
import 'package:monoon/shell/monoon_tab_bar.dart';
import 'package:monoon/theme/accent.dart';

import 'support/fake_playback.dart';
import 'support/fake_recorder.dart';

Color _shutterBorderColor(WidgetTester tester) {
  final container = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(ShutterButton),
          matching: find.byType(Container),
        )
        .first,
  );
  final decoration = container.decoration! as BoxDecoration;
  return (decoration.border! as Border).top.color;
}

/// 화면 전환이 끝날 만큼 시간을 보낸다.
///
/// 지도에는 끝나지 않는 움직임이 있어서 pumpAndSettle을 쓸 수 없다.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// 카메라와 영상 재생 장치 없이 앱 전체를 띄운다.
Widget _app({FakePlaybacks? playbacks}) => MonoonApp(
  recorderFactory: FakeRecorder.new,
  previewBuilder: fakeVideoPreview,
  playbackFactory: (playbacks ?? FakePlaybacks()).call,
);

void main() {
  testWidgets('앱을 열면 지도 탭에서 시작하고 탭 네 개와 셔터가 보인다', (tester) async {
    await tester.pumpWidget(_app());

    for (final tab in MonoonTab.values) {
      expect(
        find.descendant(
          of: find.byType(MonoonTabBar),
          matching: find.text(tab.label),
        ),
        findsOneWidget,
      );
    }
    expect(find.byType(ShutterButton), findsOneWidget);
    expect(find.byType(MapPage), findsOneWidget);
    expect(find.text('성수역 · 내 칸'), findsOneWidget);
  });

  testWidgets('탭을 누르면 그 탭의 화면으로 바뀐다', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.bySemanticsLabel('이웃'));
    await _settle(tester);

    expect(find.textContaining('이웃의 영상이 모일 자리'), findsOneWidget);
    expect(find.text('성수역 · 내 칸'), findsNothing);
  });

  testWidgets('다른 탭을 보는 동안에는 지도의 움직임이 멈춘다', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.bySemanticsLabel('이웃'));
    // 지도의 움직임이 계속 돌면 여기서 끝나지 않고 시간 초과가 난다.
    await tester.pumpAndSettle();

    expect(find.textContaining('이웃의 영상이 모일 자리'), findsOneWidget);
  });

  testWidgets('셔터를 누르면 찍기 화면이 열리고 닫을 수 있다', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.byType(ShutterButton));
    await _settle(tester);
    expect(find.text('눌러서 찍기 · 최대 5초'), findsOneWidget);

    await tester.tap(find.byTooltip('닫기'));
    await _settle(tester);
    expect(find.text('눌러서 찍기 · 최대 5초'), findsNothing);
  });

  testWidgets('강조 색의 기본값은 핑크이고, 프리셋을 고르면 셔터 테두리 색이 바뀐다', (tester) async {
    await tester.pumpWidget(_app());
    expect(_shutterBorderColor(tester), AccentPreset.pink.color);

    await tester.tap(find.bySemanticsLabel('나'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('강조 색 민트'));
    await _settle(tester);

    expect(_shutterBorderColor(tester), AccentPreset.mint.color);
  });

  group('찍어서 올리기', () {
    /// 셔터를 눌러 찍기 화면을 열고, 2초를 찍은 뒤 멈춘다.
    Future<void> record(WidgetTester tester) async {
      await tester.tap(find.byType(ShutterButton));
      await _settle(tester);
      await tester.tap(find.bySemanticsLabel('녹화 시작'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.bySemanticsLabel('녹화 멈추기'));
      await _settle(tester);
    }

    testWidgets('영상을 찍고 설명을 써서 올리면 지도의 내 칸에 올라간다', (tester) async {
      await tester.pumpWidget(_app());
      expect(find.text('영상 86'), findsOneWidget);

      await record(tester);
      expect(find.text('새 영상'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '방금 찍은 우리 동네');
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      // 지도로 돌아오고, 내 칸의 영상 개수가 하나 늘어 있다.
      expect(find.byType(MapPage), findsOneWidget);
      expect(find.text('새 영상'), findsNothing);
      expect(find.text('영상 87'), findsOneWidget);
      expect(find.text('영상 86'), findsNothing);
      expect(find.text('성수역 칸에 올라갔어요'), findsOneWidget);
    });

    testWidgets('올린 뒤 내 칸을 누르면 방금 올린 영상이 먼저 나오고 재생된다', (tester) async {
      final playbacks = FakePlaybacks();
      await tester.pumpWidget(_app(playbacks: playbacks));

      await record(tester);
      await tester.enterText(find.byType(TextField), '방금 찍은 우리 동네');
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      await tester.tap(find.text('성수역 · 내 칸'));
      await _settle(tester);

      expect(find.text('나님'), findsOneWidget);
      expect(find.text('방금 찍은 우리 동네'), findsOneWidget);
      expect(find.text('최근 24시간 · 영상 87개'), findsOneWidget);

      // 찍어 둔 파일을 재생한다.
      expect(playbacks.created.single.filePath, '/fake/video.mp4');
      expect(playbacks.created.single.played, 1);
      expect(
        find.byKey(const Key('fake-playback-/fake/video.mp4')),
        findsOneWidget,
      );
    });

    testWidgets('다른 탭에서 올려도 지도로 돌아온다', (tester) async {
      await tester.pumpWidget(_app());
      await tester.tap(find.bySemanticsLabel('나'));
      await _settle(tester);

      await record(tester);
      await tester.tap(find.text('올리기'));
      await _settle(tester);

      expect(find.text('성수역 · 내 칸'), findsOneWidget);
      expect(find.text('영상 87'), findsOneWidget);
    });

    testWidgets('설명 쓰는 화면에서 다시 찍기를 누르면 찍기 화면으로 돌아간다', (tester) async {
      await tester.pumpWidget(_app());

      await record(tester);
      await tester.tap(find.byTooltip('다시 찍기'));
      await _settle(tester);

      expect(find.text('눌러서 찍기 · 최대 5초'), findsOneWidget);
      expect(find.text('새 영상'), findsNothing);
    });

    testWidgets('찍다가 그만두면 아무것도 올라가지 않는다', (tester) async {
      await tester.pumpWidget(_app());

      await record(tester);
      await tester.tap(find.byTooltip('다시 찍기'));
      await _settle(tester);
      await tester.tap(find.byTooltip('닫기'));
      await _settle(tester);

      expect(find.byType(MapPage), findsOneWidget);
      expect(find.text('영상 86'), findsOneWidget);
      expect(find.text('성수역 칸에 올라갔어요'), findsNothing);
    });
  });
}
