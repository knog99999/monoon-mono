import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/app/app.dart';
import 'package:monoon/app/shell/monoon_tab_bar.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/features/viewing/screens/video_viewer_page.dart';

import '../support/fake_overrides.dart';
import '../support/fake_playback.dart';

/// 화면 전환이 끝날 만큼 시간을 보낸다.
///
/// 지도에는 끝나지 않는 움직임이 있어서 pumpAndSettle을 쓸 수 없다.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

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

/// 화면 낭독(VoiceOver, TalkBack)은 화면을 누르는 대신 접근성 노드의 동작을 실행한다.
/// 그래서 이름만 읽히고 동작이 연결되지 않은 버튼은 쓸 수 없다.
/// 카메라와 영상 재생 장치 없이 앱 전체를 띄운다.
Widget _app({FakePlaybacks? playbacks}) => ProviderScope(
  overrides: fakeOverrides(playbackFactory: playbacks?.call),
  child: const MonoonApp(),
);

/// 앱을 띄우고 내 위치를 확인할 때까지 기다린다.
Future<void> _pumpApp(WidgetTester tester, {FakePlaybacks? playbacks}) async {
  await tester.pumpWidget(_app(playbacks: playbacks));
  // 위치를 확인하고, 그다음 차례에 저장소에서 동네를 받아 온다.
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('하단 탭은 화면 낭독으로 고를 수 있다', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpApp(tester);

    for (final tab in MonoonTab.values) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(tab.label)),
        isSemantics(label: tab.label, isButton: true, hasTapAction: true),
        reason: tab.label,
      );
    }

    tester.semantics.tap(find.semantics.byLabel('이웃'));
    await _settle(tester);
    expect(find.textContaining('이웃의 영상이 모일 자리'), findsOneWidget);

    handle.dispose();
  });

  testWidgets('셔터는 화면 낭독으로 누를 수 있다', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpApp(tester);

    tester.semantics.tap(find.semantics.byLabel('영상 찍기'));
    await _settle(tester);
    expect(find.text('눌러서 찍기 · 최대 5초'), findsOneWidget);

    handle.dispose();
  });

  testWidgets('강조 색은 화면 낭독으로 고를 수 있다', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpApp(tester);

    tester.semantics.tap(find.semantics.byLabel('나'));
    await _settle(tester);
    tester.semantics.tap(find.semantics.byLabel('강조 색 민트'));
    await _settle(tester);

    expect(_shutterBorderColor(tester), AccentPreset.mint.color);

    handle.dispose();
  });

  testWidgets('지도의 칸은 화면 낭독으로 열 수 있다', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpApp(tester);

    tester.semantics.tap(find.semantics.byLabel('서울숲 칸, 영상 128개'));
    await _settle(tester);

    expect(find.byType(VideoViewerPage), findsOneWidget);
    expect(find.text('서울숲 칸'), findsOneWidget);

    handle.dispose();
  });
}
