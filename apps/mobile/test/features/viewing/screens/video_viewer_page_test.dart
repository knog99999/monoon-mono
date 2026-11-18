import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_comment_repository.dart';
import 'package:monoon/data/sample/sample_neighbor_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/data/sample/sample_seen_repository.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/entities/story.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/features/viewing/screens/video_viewer_page.dart';

import '../../../support/fake_playback.dart';
import '../../../support/test_app.dart';

const _screen = Size(390, 700);

// '수'는 영상 세 개를 올렸다. 가운데 것이 이 칸의 대표이고, 첫 번째는 다른 칸에서 올렸다.
final _suElsewhere = testVideo(
  '출근길 한산해요',
  likes: 4,
  author: '수',
  minutesAgo: 600,
  cellId: 'far',
  areaName: '역삼동',
);
final _suHot = testVideo('벚꽃 거의 다 폈어요', likes: 35, author: '수', minutesAgo: 90);
final _suLate = testVideo('사슴 봤어요', likes: 11, author: '수', minutesAgo: 25);
final _su = Story(videos: [_suElsewhere, _suHot, _suLate], entryIndex: 1);

// '온'과 '태'는 하나씩 올렸다.
final _onVideo = testVideo('버스킹 왔어요', likes: 14, author: '온', minutesAgo: 70);
final _on = Story(videos: [_onVideo], entryIndex: 0);
final _taeVideo = testVideo('', likes: 2, author: '태', minutesAgo: 3);
final _tae = Story(videos: [_taeVideo], entryIndex: 0);

Widget _viewer({int initialIndex = 0}) => VideoViewerPage(
  cellId: testCellId,
  cellName: '서울숲',
  videoCount: 128,
  stories: [_su, _on, _tae],
  initialIndex: initialIndex,
  now: testNow,
);

/// 화면을 위로 밀어 다음 사람으로, 아래로 밀어 이전 사람으로 넘긴다.
Future<void> _swipe(WidgetTester tester, {required bool toNext}) async {
  await tester.drag(find.byType(PageView), Offset(0, toNext ? -500 : 500));
  // 손을 뗀 뒤 페이지가 제자리에 멈출 때까지 기다린다. 영상 하나가 끝날 만큼 길지는 않게 한다.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 800));
}

/// 화면의 왼쪽 절반이나 오른쪽 절반을 누른다.
Future<void> _tapSide(WidgetTester tester, {required bool right}) async {
  await tester.tapAt(Offset(_screen.width * (right ? 0.75 : 0.25), 350));
  await tester.pump();
}

/// 지금 영상을 끝까지 본다. 영상 길이는 5초다.
///
/// 영상이 끝난 것은 5초가 지난 뒤의 첫 화면 갱신에서 알게 되므로 5초보다 조금 더 보낸다.
Future<void> _watchToEnd(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 5100));
}

/// 진행 막대의 칸 수와 지금 보는 칸의 위치를 화면 낭독용 설명에서 읽는다.
String? _position(WidgetTester tester) {
  final labels = find.bySemanticsLabel(RegExp(r'^영상 \d+개 가운데'));
  if (labels.evaluate().isEmpty) return null;
  return tester.getSemantics(labels.first).label;
}

void main() {
  group('영상 정보', () {
    testWidgets('칸 이름과 영상 개수, 영상의 올린 사람, 설명, 올린 시간, 좋아요 수를 보여준다', (
      tester,
    ) async {
      await pumpScreen(tester, _viewer());

      expect(find.text('서울숲 칸'), findsOneWidget);
      expect(find.text('최근 24시간 · 영상 128개'), findsOneWidget);
      expect(find.text('수님'), findsOneWidget);
      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);
      expect(find.text('1시간 전'), findsOneWidget);
      expect(find.text('35'), findsOneWidget);
    });

    testWidgets('설명이 없는 영상은 올린 사람과 시간만 보여준다', (tester) async {
      await pumpScreen(tester, _viewer(initialIndex: 2));

      expect(find.text('태님'), findsOneWidget);
      expect(find.text('3분 전'), findsOneWidget);
    });

    testWidgets('지금 칸이 아닌 곳에서 올린 영상은 동 이름까지만 보여준다', (tester) async {
      await pumpScreen(tester, _viewer());

      // 이 칸의 영상에는 동 이름을 붙이지 않는다.
      expect(find.textContaining('에서 올림'), findsNothing);

      await _tapSide(tester, right: false);

      expect(find.text('출근길 한산해요'), findsOneWidget);
      expect(find.text('10시간 전 · 역삼동에서 올림'), findsOneWidget);
    });
  });

  group('위아래로 다른 사람', () {
    testWidgets('고른 사람부터 보여준다', (tester) async {
      await pumpScreen(tester, _viewer(initialIndex: 1));

      expect(find.text('온님'), findsOneWidget);
      expect(find.text('수님'), findsNothing);
    });

    testWidgets('위로 밀면 다음 사람, 아래로 밀면 이전 사람이 나온다', (tester) async {
      await pumpScreen(tester, _viewer());

      await _swipe(tester, toNext: true);
      expect(find.text('온님'), findsOneWidget);
      expect(find.text('수님'), findsNothing);

      await _swipe(tester, toNext: false);
      expect(find.text('수님'), findsOneWidget);
      expect(find.text('온님'), findsNothing);
    });

    testWidgets('첫 사람에서 아래로, 마지막 사람에서 위로 밀어도 그대로다', (tester) async {
      await pumpScreen(tester, _viewer());

      await _swipe(tester, toNext: false);
      expect(find.text('수님'), findsOneWidget);

      await _swipe(tester, toNext: true);
      await _swipe(tester, toNext: true);
      expect(find.text('태님'), findsOneWidget);

      await _swipe(tester, toNext: true);
      expect(find.text('태님'), findsOneWidget);
    });

    testWidgets('다른 사람에게 갔다가 돌아오면 대표 영상부터 다시 보여준다', (tester) async {
      await pumpScreen(tester, _viewer());

      await _tapSide(tester, right: true);
      expect(find.text('사슴 봤어요'), findsOneWidget);

      await _swipe(tester, toNext: true);
      await _swipe(tester, toNext: false);

      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);
    });
  });

  group('좌우로 그 사람의 영상', () {
    testWidgets('대표 영상부터 보여주고, 진행 막대는 영상 수만큼 나뉜다', (tester) async {
      await pumpScreen(tester, _viewer());

      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);
      expect(_position(tester), '영상 3개 가운데 2번째');
    });

    testWidgets('오른쪽을 누르면 다음 영상, 왼쪽을 누르면 이전 영상이 나온다', (tester) async {
      await pumpScreen(tester, _viewer());

      await _tapSide(tester, right: true);
      expect(find.text('사슴 봤어요'), findsOneWidget);
      expect(_position(tester), '영상 3개 가운데 3번째');

      await _tapSide(tester, right: false);
      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);

      await _tapSide(tester, right: false);
      expect(find.text('출근길 한산해요'), findsOneWidget);
      expect(_position(tester), '영상 3개 가운데 1번째');
    });

    testWidgets('마지막 영상에서 오른쪽을 누르면 첫 영상으로 돌아간다', (tester) async {
      await pumpScreen(tester, _viewer());

      await _tapSide(tester, right: true);
      await _tapSide(tester, right: true);

      expect(find.text('출근길 한산해요'), findsOneWidget);
      expect(_position(tester), '영상 3개 가운데 1번째');
    });

    testWidgets('첫 영상에서 왼쪽을 눌러도 첫 영상에 머문다', (tester) async {
      await pumpScreen(tester, _viewer());

      await _tapSide(tester, right: false);
      await _tapSide(tester, right: false);

      expect(find.text('출근길 한산해요'), findsOneWidget);
    });

    testWidgets('옆으로 밀어서는 영상이 넘어가지 않는다', (tester) async {
      await pumpScreen(tester, _viewer());

      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);
    });

    testWidgets('영상이 하나뿐인 사람은 눌러도 넘어가지 않고, 막대도 나뉘지 않는다', (tester) async {
      await pumpScreen(tester, _viewer(initialIndex: 1));

      expect(_position(tester), isNull);
      expect(find.bySemanticsLabel('다음 영상'), findsNothing);

      await _tapSide(tester, right: true);
      expect(find.text('버스킹 왔어요'), findsOneWidget);
    });

    testWidgets('좌우 넘기기는 화면 낭독으로도 할 수 있다', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, _viewer());

      tester.semantics.tap(find.semantics.byLabel('다음 영상'));
      await tester.pump();
      expect(find.text('사슴 봤어요'), findsOneWidget);

      tester.semantics.tap(find.semantics.byLabel('이전 영상'));
      await tester.pump();
      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);

      handle.dispose();
    });
  });

  group('이어 재생', () {
    testWidgets('영상이 끝나면 그 사람의 다음 영상이 재생된다', (tester) async {
      await pumpScreen(tester, _viewer());
      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);

      await _watchToEnd(tester);

      expect(find.text('사슴 봤어요'), findsOneWidget);
    });

    testWidgets('마지막 영상이 끝나면 그 사람의 첫 영상으로 돌아간다', (tester) async {
      await pumpScreen(tester, _viewer());

      await _watchToEnd(tester);
      await _watchToEnd(tester);

      expect(find.text('출근길 한산해요'), findsOneWidget);
      expect(find.text('수님'), findsOneWidget);
    });

    testWidgets('아무리 오래 두어도 다른 사람으로 넘어가지 않는다', (tester) async {
      await pumpScreen(tester, _viewer());

      for (var i = 0; i < 8; i++) {
        await _watchToEnd(tester);
      }

      expect(find.text('수님'), findsOneWidget);
      expect(find.text('온님'), findsNothing);
    });

    testWidgets('영상이 하나뿐이면 끝난 뒤 같은 영상을 다시 재생한다', (tester) async {
      await pumpScreen(tester, _viewer(initialIndex: 1));

      await _watchToEnd(tester);
      await _watchToEnd(tester);

      expect(find.text('버스킹 왔어요'), findsOneWidget);
    });

    testWidgets('눌러서 넘기면 넘긴 영상을 처음부터 재생한다', (tester) async {
      await pumpScreen(tester, _viewer());

      // 4초쯤 본 뒤에 넘긴다. 처음부터 재생하지 않으면 1초 뒤에 또 넘어간다.
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      await _tapSide(tester, right: true);
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('사슴 봤어요'), findsOneWidget);
    });

    testWidgets('기기에서 움직임 줄이기를 켜도 영상 길이만큼 재생한 뒤에 넘어간다', (tester) async {
      // 화면의 설정값만 바꾸는 것이 아니라, 기기의 접근성 설정 자체를 켠다.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpScreen(tester, _viewer(), reduceMotion: true);

      // 5초가 되기 전에는 넘어가지 않는다.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 3100));
      expect(find.text('사슴 봤어요'), findsOneWidget);
    });

    testWidgets('넘기다 멈춘 사이에 다음 사람의 영상이 먼저 흘러가지 않는다', (tester) async {
      // 영상이 하나뿐인 '온'을 보다가, 영상이 여러 개인 '수'를 조금만 끌어온 채로 멈춘다.
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: testCellId,
          cellName: '서울숲',
          videoCount: 128,
          stories: [_on, _su],
          now: testNow,
        ),
      );
      expect(find.text('온님'), findsOneWidget);

      final gesture = await tester.startGesture(const Offset(195, 500));
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveBy(const Offset(0, -90));
      await tester.pump();
      // 절반을 넘기지 않았으니 아직 '온'을 보고 있다.

      // 손을 멈춘 채 영상 하나가 끝나고도 남을 시간을 보낸다.
      await tester.pump(const Duration(milliseconds: 5100));
      await tester.pump(const Duration(seconds: 1));

      // 마저 넘긴다.
      await gesture.moveBy(const Offset(0, -400));
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 800));

      // '수'의 영상은 처음 보여줄 영상부터 시작해야 한다.
      expect(find.text('수님'), findsOneWidget);
      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);
      expect(_position(tester), '영상 3개 가운데 2번째');
    });

    testWidgets('움직임 줄이기를 켜도 이어 재생은 된다', (tester) async {
      await pumpScreen(tester, _viewer(), reduceMotion: true);

      await _watchToEnd(tester);

      expect(find.text('사슴 봤어요'), findsOneWidget);
    });
  });

  group('본 영상 기록', () {
    testWidgets('재생이 시작된 영상을 본 것으로 기록한다', (tester) async {
      final seen = SampleSeenRepository();
      await pumpScreen(tester, _viewer(), seen: seen);

      expect(seen.hasSeen(_suHot.id), isTrue);
      // 아직 재생하지 않은 영상은 기록하지 않는다.
      expect(seen.hasSeen(_suLate.id), isFalse);
      expect(seen.hasSeen(_suElsewhere.id), isFalse);
      expect(seen.hasSeen(_onVideo.id), isFalse);
    });

    testWidgets('눌러서 넘긴 영상도 기록한다', (tester) async {
      final seen = SampleSeenRepository();
      await pumpScreen(tester, _viewer(), seen: seen);

      await _tapSide(tester, right: true);

      expect(seen.hasSeen(_suLate.id), isTrue);
    });

    testWidgets('이어 재생으로 넘어간 영상도 기록한다', (tester) async {
      final seen = SampleSeenRepository();
      await pumpScreen(tester, _viewer(), seen: seen);

      await _watchToEnd(tester);

      expect(seen.hasSeen(_suLate.id), isTrue);
    });

    testWidgets('다른 사람으로 넘기면 그 사람의 영상을 기록한다', (tester) async {
      final seen = SampleSeenRepository();
      await pumpScreen(tester, _viewer(), seen: seen);

      await _swipe(tester, toNext: true);

      expect(seen.hasSeen(_onVideo.id), isTrue);
      expect(seen.hasSeen(_taeVideo.id), isFalse);
    });

    testWidgets('넘기다가 일부만 보인 영상은 기록하지 않는다', (tester) async {
      final seen = SampleSeenRepository();
      await pumpScreen(tester, _viewer(), seen: seen);

      // 다음 사람의 화면을 조금만 끌어올렸다가 놓아서 제자리로 돌아온다.
      final gesture = await tester.startGesture(const Offset(195, 500));
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveBy(const Offset(0, -90));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('수님'), findsOneWidget);
      expect(seen.hasSeen(_onVideo.id), isFalse);
    });
  });

  group('올린 영상 재생', () {
    // '나'는 이 기기에서 찍은 영상 두 개를 올렸다. 올릴 때 잰 길이는 5초지만 실제 길이는 3초다.
    final mine1 = testVideo('첫 영상', author: '나', filePath: '/mine/1.mp4');
    final mine2 = testVideo('둘째 영상', author: '나', filePath: '/mine/2.mp4');
    final single = Story(videos: [mine1], entryIndex: 0);
    final pair = Story(videos: [mine1, mine2], entryIndex: 0);

    Widget viewer(List<Story> stories) => VideoViewerPage(
      cellId: testCellId,
      cellName: '서울숲',
      videoCount: 128,
      stories: stories,
      now: testNow,
    );

    /// 실제 영상 길이인 3초가 지나 영상이 끝나게 한다.
    Future<void> watchToRealEnd(WidgetTester tester) =>
        tester.pump(const Duration(milliseconds: 3100));

    Finder view(String path) => find.byKey(Key('fake-playback-$path'));

    testWidgets('준비되면 색 배경 위에서 영상을 재생한다', (tester) async {
      final playbacks = FakePlaybacks();
      await pumpScreen(
        tester,
        viewer([single]),
        playbackFactory: playbacks.call,
      );
      await tester.pump();

      expect(playbacks.created.single.filePath, '/mine/1.mp4');
      expect(playbacks.created.single.played, 1);
      expect(view('/mine/1.mp4'), findsOneWidget);
      // 곧 영상이 덮을 자리라 재생 아이콘은 보이지 않는다.
      expect(findIcon(MonoonIcons.playFill), findsNothing);
    });

    testWidgets('기기에 파일이 없는 다른 사람의 영상은 주소로 재생한다', (tester) async {
      final playbacks = FakePlaybacks();
      const url = 'asset:assets/sample_videos/a.mp4';
      final others = testVideo('다른 사람 영상', author: '다', videoUrl: url);
      await pumpScreen(
        tester,
        viewer([
          Story(videos: [others], entryIndex: 0),
        ]),
        playbackFactory: playbacks.call,
      );
      await tester.pump();

      expect(playbacks.created.single.filePath, url);
      expect(playbacks.created.single.played, 1);
      expect(view(url), findsOneWidget);
      expect(findIcon(MonoonIcons.playFill), findsNothing);
    });

    testWidgets('파일이 없는 영상은 재생 장치를 만들지 않고 색 배경만 보여준다', (tester) async {
      final playbacks = FakePlaybacks();
      await pumpScreen(tester, _viewer(), playbackFactory: playbacks.call);
      await _watchToEnd(tester);

      expect(playbacks.created, isEmpty);
      expect(findIcon(MonoonIcons.playFill), findsOneWidget);
    });

    testWidgets('준비되는 동안에는 색 배경만 보이고, 재생도 본 영상 기록도 시작하지 않는다', (tester) async {
      final playbacks = FakePlaybacks()..gate = Completer<void>();
      final seen = SampleSeenRepository();
      await pumpScreen(
        tester,
        viewer([pair]),
        playbackFactory: playbacks.call,
        seen: seen,
      );

      // 아무리 기다려도 준비가 끝나기 전에는 다음 영상으로 넘어가지 않는다.
      await tester.pump(const Duration(seconds: 12));
      expect(view('/mine/1.mp4'), findsNothing);
      expect(playbacks.created.single.played, 0);
      expect(seen.hasSeen(mine1.id), isFalse);
      expect(find.text('첫 영상'), findsOneWidget);

      // 준비가 끝나면 그때부터 재생한다.
      playbacks.gate!.complete();
      await tester.pump();
      await tester.pump();
      expect(view('/mine/1.mp4'), findsOneWidget);
      expect(playbacks.created.single.played, 1);
      expect(seen.hasSeen(mine1.id), isTrue);
    });

    testWidgets('영상이 하나뿐이면 실제 길이만큼 지난 뒤 같은 재생 장치로 처음부터 다시 재생한다', (
      tester,
    ) async {
      final playbacks = FakePlaybacks();
      await pumpScreen(
        tester,
        viewer([single]),
        playbackFactory: playbacks.call,
      );
      await tester.pump();

      // 올릴 때 잰 5초가 아니라 실제 길이인 3초를 따른다.
      await tester.pump(const Duration(milliseconds: 2500));
      expect(playbacks.created.single.played, 1);
      await tester.pump(const Duration(milliseconds: 600));
      expect(playbacks.created.single.played, 2);

      expect(playbacks.created, hasLength(1));
      expect(playbacks.open, hasLength(1));
    });

    testWidgets('영상이 끝나 다음 영상으로 넘어가면 이전 재생 장치를 끄고 새로 재생한다', (tester) async {
      final playbacks = FakePlaybacks();
      await pumpScreen(tester, viewer([pair]), playbackFactory: playbacks.call);
      await tester.pump();

      await watchToRealEnd(tester);
      await tester.pump();

      expect(find.text('둘째 영상'), findsOneWidget);
      expect(playbacks.created.map((p) => p.filePath), [
        '/mine/1.mp4',
        '/mine/2.mp4',
      ]);
      expect(playbacks.created.first.disposed, isTrue);
      expect(playbacks.created.last.played, 1);
      expect(view('/mine/1.mp4'), findsNothing);
      expect(view('/mine/2.mp4'), findsOneWidget);
    });

    testWidgets('눌러서 넘겨도 이전 재생 장치를 끄고 넘긴 영상을 재생한다', (tester) async {
      final playbacks = FakePlaybacks();
      await pumpScreen(tester, viewer([pair]), playbackFactory: playbacks.call);
      await tester.pump();

      await _tapSide(tester, right: true);
      await tester.pump();

      expect(playbacks.open.single.filePath, '/mine/2.mp4');
      expect(playbacks.open.single.played, 1);
    });

    testWidgets('준비되는 도중에 다른 영상으로 넘기면, 뒤늦게 준비된 영상은 재생하지 않는다', (tester) async {
      final gate = Completer<void>();
      final playbacks = FakePlaybacks()..gate = gate;
      await pumpScreen(tester, viewer([pair]), playbackFactory: playbacks.call);

      // 첫 영상이 준비되기 전에 둘째 영상으로 넘긴다. 둘째 영상은 바로 준비된다.
      playbacks.gate = null;
      await _tapSide(tester, right: true);
      await tester.pump();
      expect(playbacks.created.last.played, 1);

      // 뒤늦게 첫 영상의 준비가 끝난다.
      gate.complete();
      await tester.pump();
      await tester.pump();

      expect(playbacks.created.first.disposed, isTrue);
      expect(playbacks.created.first.played, 0);
      expect(view('/mine/1.mp4'), findsNothing);
      expect(view('/mine/2.mp4'), findsOneWidget);
      expect(find.text('둘째 영상'), findsOneWidget);
    });

    testWidgets('다른 사람으로 넘기면 재생 장치를 끄고, 돌아오면 다시 재생한다', (tester) async {
      final playbacks = FakePlaybacks();
      await pumpScreen(
        tester,
        viewer([single, _on]),
        playbackFactory: playbacks.call,
      );
      await tester.pump();

      await _swipe(tester, toNext: true);
      expect(find.text('온님'), findsOneWidget);
      expect(playbacks.open, isEmpty);

      await _swipe(tester, toNext: false);
      await tester.pump();
      expect(playbacks.created, hasLength(2));
      expect(playbacks.open.single.played, 1);
    });

    testWidgets('화면을 닫으면 재생 장치를 끈다', (tester) async {
      final playbacks = FakePlaybacks();
      await pumpScreen(
        tester,
        viewer([single]),
        playbackFactory: playbacks.call,
      );
      await tester.pump();
      expect(playbacks.open, hasLength(1));

      await tester.pumpWidget(const SizedBox());

      expect(playbacks.open, isEmpty);
    });

    testWidgets('준비되는 도중에 화면을 닫아도 재생 장치를 끈다', (tester) async {
      final playbacks = FakePlaybacks()..gate = Completer<void>();
      await pumpScreen(
        tester,
        viewer([single]),
        playbackFactory: playbacks.call,
      );
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      playbacks.gate!.complete();
      await tester.pump();

      expect(playbacks.open, isEmpty);
      expect(playbacks.created.single.played, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('불러오지 못하면 색 배경을 그대로 두고, 올릴 때 잰 길이만큼 지난 뒤 다음 영상으로 넘어간다', (
      tester,
    ) async {
      final playbacks = FakePlaybacks()..fails = true;
      final seen = SampleSeenRepository();
      await pumpScreen(
        tester,
        viewer([pair]),
        playbackFactory: playbacks.call,
        seen: seen,
      );
      await tester.pump();
      await tester.pump();

      expect(view('/mine/1.mp4'), findsNothing);
      expect(playbacks.created.single.disposed, isTrue);
      expect(seen.hasSeen(mine1.id), isTrue);
      expect(find.text('첫 영상'), findsOneWidget);

      await _watchToEnd(tester);
      expect(find.text('둘째 영상'), findsOneWidget);
    });

    testWidgets('영상 길이를 알 수 없으면 올릴 때 잰 길이를 쓴다', (tester) async {
      final playbacks = FakePlaybacks()..length = Duration.zero;
      await pumpScreen(
        tester,
        viewer([single]),
        playbackFactory: playbacks.call,
      );
      await tester.pump();

      await tester.pump(const Duration(seconds: 4));
      expect(playbacks.created.single.played, 1);
      await tester.pump(const Duration(milliseconds: 1200));
      expect(playbacks.created.single.played, 2);
    });
  });

  group('댓글', () {
    /// 댓글 창을 연다.
    Future<void> openComments(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel('댓글'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    /// 댓글 창을 닫는다.
    Future<void> closeComments(WidgetTester tester) async {
      await tester.tapAt(const Offset(195, 60));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('처음부터 댓글 창을 열어 두라고 하면, 열린 동안 영상이 멈춰 있다가 닫으면 재생한다', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: testCellId,
          cellName: '서울숲',
          videoCount: 4,
          stories: [_su, _on],
          now: testNow,
          showCommentsOnOpen: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('아직 댓글이 없어요'), findsOneWidget);
      // 창이 떠 있는 동안에는 5초가 지나도 다음 영상으로 넘어가지 않는다.
      await tester.pump(const Duration(seconds: 6));
      await closeComments(tester);
      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);

      // 닫으면 처음부터 재생해, 5초 뒤에 다음 영상으로 넘어간다.
      await _watchToEnd(tester);
      expect(find.text('사슴 봤어요'), findsOneWidget);
    });

    testWidgets('처음에 연 댓글 창은 다른 사람으로 넘겼다 돌아와도 다시 열리지 않는다', (tester) async {
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: testCellId,
          cellName: '서울숲',
          videoCount: 4,
          stories: [_su, _on],
          now: testNow,
          showCommentsOnOpen: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await closeComments(tester);

      await _swipe(tester, toNext: true);
      await _swipe(tester, toNext: false);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);
      expect(find.text('아직 댓글이 없어요'), findsNothing);
    });

    testWidgets('댓글 버튼 아래에 그 영상의 댓글 수를 보여준다', (tester) async {
      final handle = tester.ensureSemantics();
      final comments = SampleCommentRepository(seed: false);
      await comments.add(videoId: _suHot.id, text: '가');
      await comments.add(videoId: _suHot.id, text: '나');
      await pumpScreen(tester, _viewer(), comments: comments);

      expect(
        tester.getSemantics(find.bySemanticsLabel('댓글')),
        isSemantics(label: '댓글', value: '2개', isButton: true),
      );
      handle.dispose();
    });

    testWidgets('누르면 아래에서 댓글 창이 열리고, 댓글이 없으면 첫 댓글을 권한다', (tester) async {
      await pumpScreen(tester, _viewer());

      await openComments(tester);

      expect(find.text('아직 댓글이 없어요'), findsOneWidget);
      expect(find.text('댓글 달기'), findsOneWidget);
      // 영상은 그대로 위쪽에 보인다.
      expect(find.text('서울숲 칸'), findsOneWidget);
    });

    testWidgets('댓글을 쓰고 보내면 맨 아래에 붙고 댓글 수가 는다', (tester) async {
      final comments = SampleCommentRepository(seed: false);
      await comments.add(
        videoId: _suHot.id,
        text: '먼저 단 댓글',
        now: testNow.subtract(const Duration(minutes: 5)),
      );
      await pumpScreen(tester, _viewer(), comments: comments);
      await openComments(tester);

      await tester.enterText(find.byType(TextField), '  저도 봤어요  ');
      await tester.pump();
      await tester.tap(find.byTooltip('보내기'));
      await tester.pump();
      await tester.pump();

      final texts = (await comments.watch(_suHot.id).first).map((c) => c.text);
      expect(texts, ['먼저 단 댓글', '저도 봤어요']);
      expect(find.text('저도 봤어요'), findsOneWidget);
      expect(find.text('댓글 2'), findsOneWidget);
      // 보낸 뒤에는 입력창이 비워진다.
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });

    testWidgets('키보드가 올라오면 입력창이 키보드 위로 올라간다', (tester) async {
      await pumpScreen(tester, _viewer());
      await openComments(tester);

      // 키보드가 화면 아래 300만큼을 덮는다.
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final input = tester.getRect(find.byType(TextField));
      expect(input.bottom, lessThanOrEqualTo(_screen.height - 300));
      expect(input.top, greaterThan(0));
    });

    testWidgets('공백만 쓰면 보낼 수 없다', (tester) async {
      await pumpScreen(tester, _viewer());
      await openComments(tester);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();

      final send = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip('보내기'),
          matching: find.byType(IconButton),
        ),
      );
      expect(send.onPressed, isNull);
    });

    testWidgets('다른 사람의 영상에 단 댓글은 그 영상에만 보인다', (tester) async {
      final comments = SampleCommentRepository(seed: false);
      await comments.add(videoId: _suLate.id, text: '사슴 어디요?');
      await pumpScreen(tester, _viewer(), comments: comments);

      await openComments(tester);
      expect(find.text('사슴 어디요?'), findsNothing);
      await closeComments(tester);

      await _tapSide(tester, right: true);
      await openComments(tester);
      expect(find.text('사슴 어디요?'), findsOneWidget);
    });

    testWidgets('댓글 좋아요를 누르면 숫자가 늘고 강조 색이 된다', (tester) async {
      final comments = SampleCommentRepository(seed: false);
      await comments.add(videoId: _suHot.id, text: '예뻐요');
      await pumpScreen(tester, _viewer(), comments: comments);
      await openComments(tester);

      await tester.tap(find.bySemanticsLabel('댓글 좋아요'));
      await tester.pump();
      await tester.pump();

      expect(find.bySemanticsLabel('댓글 좋아요 취소'), findsOneWidget);
      final hearts = tester.widgetList<MonoonIcon>(
        findIcon(MonoonIcons.heartFill),
      );
      expect(
        hearts.where((icon) => icon.size == 18).single.color,
        AccentPreset.pink.color,
      );
    });

    testWidgets('다른 사람의 댓글에는 지우기가 없다', (tester) async {
      final cat = sampleNeighborhood.cells[HexOffset.center]!.posts.firstWhere(
        (post) => post.caption == '편의점 앞 고양이 또 왔어요',
      );
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: cat.cellId,
          cellName: '성수역',
          videoCount: 1,
          stories: [
            Story(videos: [cat], entryIndex: 0),
          ],
          now: testNow,
        ),
        comments: SampleCommentRepository(now: testNow),
      );
      await openComments(tester);

      expect(find.text('저도 아까 봤어요 치즈냥이죠?'), findsOneWidget);
      expect(find.text('지우기'), findsNothing);
    });

    testWidgets('내 댓글은 한 번 물은 뒤 지울 수 있다', (tester) async {
      final comments = SampleCommentRepository(now: testNow);
      final cat = await comments.add(videoId: _suHot.id, text: '내 댓글');
      await pumpScreen(tester, _viewer(), comments: comments);
      await openComments(tester);

      expect(find.text('지우기'), findsOneWidget);

      await tester.tap(find.text('지우기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('댓글을 지울까요?'), findsOneWidget);

      // 두기를 누르면 그대로 남는다.
      await tester.tap(find.text('두기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('내 댓글'), findsOneWidget);

      await tester.tap(find.text('지우기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.widgetWithText(TextButton, '지우기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('내 댓글'), findsNothing);
      expect(await comments.watch(_suHot.id).first, isNot(contains(cat)));
    });

    testWidgets('댓글 창을 연 동안에는 재생 시계가 멈추고 다음 영상으로 넘어가지 않는다', (tester) async {
      await pumpScreen(tester, _viewer());
      await tester.pump(const Duration(seconds: 2));
      final before = _position(tester);

      await openComments(tester);
      await tester.pump(const Duration(seconds: 10));
      await closeComments(tester);

      // 10초가 지났지만 아직 처음 보던 영상이다.
      expect(_position(tester), before);
      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);

      // 닫으면 멈춘 곳부터 이어서 재생해, 남은 3초 뒤에 다음 영상으로 넘어간다.
      await tester.pump(const Duration(milliseconds: 3200));
      expect(find.text('사슴 봤어요'), findsOneWidget);
    });

    testWidgets('댓글 창을 연 동안에는 영상도 멈추고, 닫으면 이어서 재생한다', (tester) async {
      final playbacks = FakePlaybacks();
      final withFile = testVideo('파일 영상', author: '파', filePath: '/fake/a.mp4');
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: testCellId,
          cellName: '서울숲',
          videoCount: 1,
          stories: [
            Story(videos: [withFile], entryIndex: 0),
          ],
          now: testNow,
        ),
        playbackFactory: playbacks.call,
      );
      await tester.pump();
      final player = playbacks.created.single;
      expect(player.paused, isFalse);

      await openComments(tester);
      expect(player.paused, isTrue);

      await closeComments(tester);
      expect(player.paused, isFalse);
    });

    testWidgets('영상을 준비하는 동안 댓글 창을 열면, 준비가 끝나도 닫을 때까지 재생하지 않는다', (
      tester,
    ) async {
      final playbacks = FakePlaybacks()..gate = Completer<void>();
      final withFile = testVideo('파일 영상', author: '파', filePath: '/fake/a.mp4');
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: testCellId,
          cellName: '서울숲',
          videoCount: 1,
          stories: [
            Story(videos: [withFile], entryIndex: 0),
          ],
          now: testNow,
        ),
        playbackFactory: playbacks.call,
      );
      final player = playbacks.created.single;

      await openComments(tester);
      playbacks.gate!.complete();
      await tester.pump();
      await tester.pump();

      // 준비는 끝났지만 창이 떠 있으니 재생을 시작하지 않는다.
      expect(player.prepared, isTrue);
      expect(player.played, 0);

      // 닫으면 처음부터 재생한다.
      await closeComments(tester);
      await tester.pump();
      expect(player.played, 1);
      expect(player.paused, isFalse);
    });

    testWidgets('다음 영상을 준비하는 동안 댓글 창을 열었다 닫아도, 이전 영상의 길이로 시계를 돌리지 않는다', (
      tester,
    ) async {
      final playbacks = FakePlaybacks();
      final first = testVideo('색 배경 영상', author: '파');
      final second = testVideo('파일 영상', author: '파', filePath: '/fake/b.mp4');
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: testCellId,
          cellName: '서울숲',
          videoCount: 3,
          stories: [
            Story(videos: [first, second], entryIndex: 0),
            Story(videos: [testVideo('다음 사람 영상', author: '다')], entryIndex: 0),
          ],
          now: testNow,
        ),
        playbackFactory: playbacks.call,
      );

      // 첫 영상이 끝나면 파일이 있는 두 번째 영상을 준비하기 시작한다.
      playbacks.gate = Completer<void>();
      await _watchToEnd(tester);
      expect(find.text('파일 영상'), findsOneWidget);

      await openComments(tester);
      await closeComments(tester);

      // 아직 준비 중이니, 이전 영상의 길이(5초)가 지나도 넘어가지 않는다.
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('파일 영상'), findsOneWidget);
      expect(find.text('다음 사람 영상'), findsNothing);
    });
  });

  group('이웃', () {
    Future<void> tapNeighbor(WidgetTester tester, String label) async {
      await tester.tap(find.bySemanticsLabel(RegExp(label)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('처음 이웃으로 추가할 때는 내 위치가 보인다는 점을 안내하고 묻는다', (tester) async {
      final neighbors = SampleNeighborRepository(seed: false);
      await pumpScreen(tester, _viewer(), neighbors: neighbors);

      await tapNeighbor(tester, '^수님 이웃 추가');
      expect(find.text('수님을 이웃으로 추가할까요?'), findsOneWidget);
      expect(find.textContaining('칸의 위치가 수님에게 보여요'), findsOneWidget);

      // 취소하면 추가하지 않는다.
      await tester.tap(find.text('취소'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(await neighbors.watch().first, isEmpty);

      await tapNeighbor(tester, '^수님 이웃 추가');
      await tester.tap(find.text('추가'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect((await neighbors.watch().first).single.name, '수');
      expect(find.text('이웃'), findsOneWidget);
    });

    testWidgets('묻는 창이 떠 있는 동안에는 영상이 멈추고 다음 영상으로 넘어가지 않는다', (tester) async {
      final neighbors = SampleNeighborRepository(seed: false);
      await pumpScreen(tester, _viewer(), neighbors: neighbors);
      await tester.pump(const Duration(seconds: 2));
      final before = _position(tester);

      await tapNeighbor(tester, '^수님 이웃 추가');
      await tester.pump(const Duration(seconds: 10));
      expect(_position(tester), before);

      await tester.tap(find.text('취소'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);

      // 닫으면 멈춘 곳부터 이어서 재생한다.
      await tester.pump(const Duration(milliseconds: 3200));
      expect(find.text('사슴 봤어요'), findsOneWidget);
    });

    testWidgets('안내는 한 번만 보여주고, 다음부터는 바로 추가한다', (tester) async {
      final neighbors = SampleNeighborRepository(seed: false);
      await pumpScreen(tester, _viewer(), neighbors: neighbors);

      await tapNeighbor(tester, '^수님 이웃 추가');
      await tester.tap(find.text('추가'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await _swipe(tester, toNext: true);
      await tapNeighbor(tester, '^온님 이웃 추가');

      expect(find.text('온님을 이웃으로 추가할까요?'), findsNothing);
      expect((await neighbors.watch().first).map((n) => n.name), ['수', '온']);
    });

    testWidgets('나를 이웃으로 추가해 둔 사람을 추가하면 서로이웃으로 보인다', (tester) async {
      final neighbors = SampleNeighborRepository(seed: false);
      // 'J'는 나를 이웃으로 추가해 둔 예시 사용자다.
      final j = VideoPost(
        id: 'j-video',
        authorId: 'sample-user-J',
        author: 'J',
        caption: '달려요',
        postedAt: testNow,
        likes: 0,
        cellId: testCellId,
        areaName: '성수1가',
      );
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: testCellId,
          cellName: '서울숲',
          videoCount: 1,
          stories: [
            Story(videos: [j], entryIndex: 0),
          ],
          now: testNow,
        ),
        neighbors: neighbors,
      );

      await tapNeighbor(tester, '^J님 이웃 추가');
      await tester.tap(find.text('추가'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('서로이웃'), findsOneWidget);
    });

    testWidgets('이웃을 다시 누르면 뺄지 묻고, 빼면 다시 이웃 추가가 된다', (tester) async {
      final neighbors = SampleNeighborRepository(seed: false);
      await neighbors.add(authorId: _suHot.authorId, name: '수');
      await pumpScreen(tester, _viewer(), neighbors: neighbors);
      expect(find.text('이웃'), findsOneWidget);

      await tapNeighbor(tester, '^이웃, 수님 이웃에서 빼기');
      expect(find.text('수님을 이웃에서 뺄까요?'), findsOneWidget);
      await tester.tap(find.text('빼기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(await neighbors.watch().first, isEmpty);
      expect(find.text('이웃 추가'), findsOneWidget);
    });

    testWidgets('내 영상에는 이웃 버튼이 없다', (tester) async {
      final mine = VideoPost(
        id: 'mine',
        authorId: myAuthorId,
        author: myAuthorName,
        caption: '내 영상',
        postedAt: testNow,
        likes: 0,
        cellId: testCellId,
        areaName: '성수1가',
      );
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: testCellId,
          cellName: '서울숲',
          videoCount: 1,
          stories: [
            Story(videos: [mine], entryIndex: 0),
          ],
          now: testNow,
        ),
      );

      expect(find.text('이웃 추가'), findsNothing);
      expect(find.text('이웃'), findsNothing);
    });
  });

  group('장소 태그', () {
    testWidgets('장소가 붙은 영상은 설명 아래에 장소 이름을 보여준다', (tester) async {
      final tagged = VideoPost(
        id: 'tagged',
        authorId: 'user-파',
        author: '파',
        caption: '빵 나왔어요',
        postedAt: testNow,
        likes: 0,
        cellId: testCellId,
        areaName: '성수1가',
        place: const PlaceTag(
          id: 'semas-1',
          name: '골목 빵집',
          category: '빵/도넛',
          cellId: testCellId,
        ),
      );
      await pumpScreen(
        tester,
        VideoViewerPage(
          cellId: testCellId,
          cellName: '서울숲',
          videoCount: 2,
          stories: [
            Story(videos: [tagged], entryIndex: 0),
            _on,
          ],
          now: testNow,
        ),
      );

      expect(find.text('골목 빵집'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('골목 빵집')).dy,
        greaterThan(tester.getTopLeft(find.text('빵 나왔어요')).dy),
      );

      // 장소가 없는 영상에는 보이지 않는다.
      await _swipe(tester, toNext: true);
      expect(find.text('골목 빵집'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is Text && w.semanticsLabel?.startsWith('장소 ') == true,
        ),
        findsNothing,
      );
    });
  });

  group('좋아요', () {
    testWidgets('누르면 숫자가 늘고 강조 색이 되며, 다시 누르면 돌아온다', (tester) async {
      final likes = await pumpScreen(tester, _viewer());

      Color iconColor() =>
          tester.widget<MonoonIcon>(findIcon(MonoonIcons.heart)).color!;

      expect(iconColor(), Colors.white);

      await tester.tap(find.bySemanticsLabel('좋아요'));
      await tester.pump();

      expect(likes.current.isLiked(_suHot), isTrue);
      expect(find.text('36'), findsOneWidget);
      expect(
        tester.widget<MonoonIcon>(findIcon(MonoonIcons.heartFill)).color,
        AccentPreset.pink.color,
      );

      await tester.tap(find.bySemanticsLabel('좋아요 취소'));
      await tester.pump();

      expect(likes.current.isLiked(_suHot), isFalse);
      expect(find.text('35'), findsOneWidget);
      expect(iconColor(), Colors.white);
    });

    testWidgets('보고 있는 영상에만 적용된다', (tester) async {
      final likes = await pumpScreen(tester, _viewer());

      await _tapSide(tester, right: true);
      await tester.tap(find.bySemanticsLabel('좋아요'));
      await tester.pump();

      expect(likes.current.isLiked(_suLate), isTrue);
      expect(likes.current.isLiked(_suHot), isFalse);
      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('좋아요 버튼을 눌러도 영상이 넘어가지 않는다', (tester) async {
      await pumpScreen(tester, _viewer());

      await tester.tap(find.bySemanticsLabel('좋아요'));
      await tester.pump();

      expect(find.text('벚꽃 거의 다 폈어요'), findsOneWidget);
    });

    testWidgets('영상 설명과 따로 읽힌다', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, _viewer());

      // 한 덩어리로 묶이면 화면 전체가 버튼 하나로 읽혀서 설명을 따로 들을 수 없다.
      final info = tester.getSemantics(find.text('벚꽃 거의 다 폈어요'));
      expect(info.label, contains('수님'));
      expect(info.label, contains('1시간 전'));
      expect(info.label, isNot(contains('좋아요')));

      handle.dispose();
    });

    testWidgets('화면 낭독으로 누를 수 있고 좋아요 수를 읽어준다', (tester) async {
      final handle = tester.ensureSemantics();
      final likes = await pumpScreen(tester, _viewer());

      expect(
        tester.getSemantics(find.bySemanticsLabel('좋아요')),
        isSemantics(
          label: '좋아요',
          value: '35개',
          isButton: true,
          hasTapAction: true,
        ),
      );

      tester.semantics.tap(find.semantics.byLabel('좋아요'));
      await tester.pump();
      expect(likes.current.isLiked(_suHot), isTrue);

      handle.dispose();
    });
  });

  testWidgets('영상이 없는 칸은 첫 영상을 올려보라고 안내하고, 뒤로 갈 수 있다', (tester) async {
    await pumpScreen(
      tester,
      const VideoViewerPage(
        cellId: 'empty',
        cellName: '빈칸',
        videoCount: 0,
        stories: [],
      ),
    );

    expect(find.text('빈칸 칸'), findsOneWidget);
    expect(find.text('이 칸의 첫 영상을 올려보세요'), findsOneWidget);
    expect(find.byTooltip('지도로 돌아가기'), findsOneWidget);
    expect(find.bySemanticsLabel('좋아요'), findsNothing);
  });

  testWidgets('뒤로 가기 버튼을 누르면 영상이 넘어가지 않고 화면이 닫힌다', (tester) async {
    await pumpScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => _viewer())),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await settle(tester);
    expect(find.byType(VideoViewerPage), findsOneWidget);

    await tester.tap(find.byTooltip('지도로 돌아가기'));
    await settle(tester);

    expect(find.byType(VideoViewerPage), findsNothing);
  });
}
