import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_comment_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/data/sample/sample_notification_repository.dart';
import 'package:monoon/domain/entities/app_notification.dart';
import 'package:monoon/features/notifications/screens/notifications_tab.dart';
import 'package:monoon/features/viewing/screens/cell_screen.dart';
import 'package:monoon/features/viewing/screens/person_screen.dart';

import '../../../support/test_app.dart';

/// 알림 탭을 띄운다. [active]를 바꾸면 탭을 떠나거나 돌아온 것처럼 된다.
Future<void> _pumpTab(
  WidgetTester tester, {
  required SampleNotificationRepository notifications,
  ValueNotifier<bool>? active,
  SampleNeighborhoodRepository? neighborhood,
  SampleCommentRepository? comments,
}) async {
  final shown = active ?? ValueNotifier(true);
  await pumpScreen(
    tester,
    Scaffold(
      body: ValueListenableBuilder<bool>(
        valueListenable: shown,
        builder: (context, value, _) =>
            NotificationsTab(active: value, now: testNow),
      ),
    ),
    notifications: notifications,
    neighborhood: neighborhood,
    comments: comments,
  );
  await tester.pump();
}

/// 알림 탭에서 누른 뒤 다음 화면이 열릴 때까지 기다린다.
Future<void> _open(WidgetTester tester, String message) async {
  await tester.tap(find.text(message));
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

NeighborNotification _neighbor(
  String name, {
  int minutesAgo = 10,
  bool read = true,
}) => NeighborNotification(
  id: 'neighbor-$name',
  receivedAt: testNow.subtract(Duration(minutes: minutesAgo)),
  read: read,
  actorId: 'sample-user-$name',
  actorName: name,
);

void main() {
  testWidgets('알림이 없으면 좋아요나 댓글이 달리면 모인다고 안내한다', (tester) async {
    await _pumpTab(
      tester,
      notifications: SampleNotificationRepository(seed: false),
    );

    expect(find.text('아직 알림이 없어요'), findsOneWidget);
  });

  testWidgets('종류마다 누가 무엇을 했는지와 받은 시간을 보여주고, 댓글 알림에는 댓글을 보여준다', (tester) async {
    final notifications = SampleNotificationRepository(seed: false)
      ..receive(_neighbor('수', minutesAgo: 120))
      ..receive(
        HotCellNotification(
          id: 'hot',
          receivedAt: testNow.subtract(const Duration(minutes: 40)),
          read: true,
          cellId: 'sample-se',
          cellName: '한강공원',
        ),
      )
      ..receive(
        LikeNotification(
          id: 'like',
          receivedAt: testNow.subtract(const Duration(minutes: 5)),
          read: true,
          actorId: 'sample-user-J',
          actorName: 'J',
          videoId: 'v',
          videoAuthorId: myAuthorId,
        ),
      )
      ..receive(
        CommentNotification(
          id: 'comment',
          receivedAt: testNow,
          read: true,
          actorId: 'sample-user-민',
          actorName: '민',
          videoId: 'v',
          videoAuthorId: myAuthorId,
          text: '여기 어디예요?',
        ),
      );
    await _pumpTab(tester, notifications: notifications);

    expect(find.text('민님이 내 영상에 댓글을 달았어요'), findsOneWidget);
    expect(find.text('여기 어디예요?'), findsOneWidget);
    expect(find.text('방금'), findsOneWidget);
    expect(find.text('J님이 내 영상을 좋아해요'), findsOneWidget);
    expect(find.text('5분 전'), findsOneWidget);
    expect(find.text('한강공원 칸에 영상이 몰리고 있어요'), findsOneWidget);
    expect(find.text('수님이 나를 이웃으로 추가했어요'), findsOneWidget);
    expect(find.text('2시간 전'), findsOneWidget);

    // 최근에 받은 것이 위에 온다.
    final tops = [
      for (final text in [
        '민님이 내 영상에 댓글을 달았어요',
        'J님이 내 영상을 좋아해요',
        '한강공원 칸에 영상이 몰리고 있어요',
        '수님이 나를 이웃으로 추가했어요',
      ])
        tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, [...tops]..sort());
  });

  testWidgets('탭을 보면 읽은 것으로 치고, 이번에 처음 본 알림은 새 알림으로 구분한다', (tester) async {
    final notifications = SampleNotificationRepository(seed: false)
      ..receive(_neighbor('수'))
      ..receive(_neighbor('J', read: false));
    await _pumpTab(tester, notifications: notifications);
    await tester.pump();

    expect((await notifications.watch().first).every((n) => n.read), isTrue);
    expect(find.bySemanticsLabel(RegExp('^새 알림, J님')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^수님')), findsOneWidget);
  });

  testWidgets('보고 있지 않은 탭은 읽은 것으로 치지 않고, 탭을 떠나면 새 알림 표시를 지운다', (tester) async {
    final active = ValueNotifier(false);
    final notifications = SampleNotificationRepository(seed: false)
      ..receive(_neighbor('J', read: false));
    await _pumpTab(tester, notifications: notifications, active: active);
    await tester.pump();
    expect((await notifications.watch().first).single.read, isFalse);

    active.value = true;
    await tester.pump();
    await tester.pump();
    expect((await notifications.watch().first).single.read, isTrue);
    expect(find.bySemanticsLabel(RegExp('^새 알림, J님')), findsOneWidget);

    active.value = false;
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('^새 알림')), findsNothing);
  });

  testWidgets('탭 위에 다른 창이 떠 있는 동안 온 알림은 읽지 않고, 창이 닫히면 읽는다', (tester) async {
    final notifications = SampleNotificationRepository(seed: false);
    await _pumpTab(tester, notifications: notifications);

    // 화면 전체를 덮지 않는 창이라, 아래의 탭은 계속 살아 있다.
    unawaited(
      showDialog<void>(
        context: tester.element(find.byType(NotificationsTab)),
        builder: (_) => const AlertDialog(content: Text('창')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    notifications.receive(_neighbor('민', read: false));
    await tester.pump();
    await tester.pump();
    expect((await notifications.watch().first).single.read, isFalse);

    Navigator.of(tester.element(find.text('창'))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();

    expect((await notifications.watch().first).single.read, isTrue);
    expect(find.bySemanticsLabel(RegExp('^새 알림, 민님')), findsOneWidget);
  });

  testWidgets('탭을 보고 있는 동안 새로 온 알림도 바로 읽은 것으로 치고 새 알림으로 구분한다', (tester) async {
    final notifications = SampleNotificationRepository(seed: false);
    await _pumpTab(tester, notifications: notifications);

    notifications.receive(_neighbor('민', read: false));
    await tester.pump();
    await tester.pump();

    expect((await notifications.watch().first).single.read, isTrue);
    expect(find.bySemanticsLabel(RegExp('^새 알림, 민님')), findsOneWidget);
  });

  testWidgets('알림은 화면 낭독으로 읽고 열 수 있다', (tester) async {
    final handle = tester.ensureSemantics();
    final notifications = SampleNotificationRepository(seed: false)
      ..receive(_neighbor('J'));
    await _pumpTab(tester, notifications: notifications);

    final label = 'J님이 나를 이웃으로 추가했어요, 10분 전';
    expect(
      tester.getSemantics(find.bySemanticsLabel(label)),
      isSemantics(label: label, isButton: true, hasTapAction: true),
    );

    tester.semantics.tap(find.semantics.byLabel(label));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('J님의 영상'), findsOneWidget);

    handle.dispose();
  });

  group('누르면', () {
    testWidgets('핫한 칸 알림은 그 칸의 영상을 연다', (tester) async {
      final notifications = SampleNotificationRepository(seed: false)
        ..receive(
          HotCellNotification(
            id: 'hot',
            receivedAt: testNow,
            cellId: 'sample-se',
            cellName: '한강공원',
          ),
        );
      await _pumpTab(tester, notifications: notifications);

      await _open(tester, '한강공원 칸에 영상이 몰리고 있어요');

      expect(find.byType(CellScreen), findsOneWidget);
      expect(find.text('한강공원 칸'), findsOneWidget);
    });

    testWidgets('이웃 추가 알림은 그 사람의 최근 영상을 연다', (tester) async {
      final notifications = SampleNotificationRepository(seed: false)
        ..receive(_neighbor('J'));
      await _pumpTab(tester, notifications: notifications);

      await _open(tester, 'J님이 나를 이웃으로 추가했어요');

      expect(find.byType(PersonScreen), findsOneWidget);
      expect(find.text('J님의 영상'), findsOneWidget);
    });

    testWidgets('좋아요 알림은 내 영상을 그 영상부터 연다', (tester) async {
      final neighborhood = SampleNeighborhoodRepository();
      final older = await neighborhood.postVideo(
        place: samplePlace,
        filePath: '/a.mp4',
        length: const Duration(seconds: 3),
        caption: '먼저 올린 영상',
        now: testNow.subtract(const Duration(minutes: 30)),
      );
      await neighborhood.postVideo(
        place: samplePlace,
        filePath: '/b.mp4',
        length: const Duration(seconds: 3),
        caption: '나중에 올린 영상',
        now: testNow,
      );
      final notifications = SampleNotificationRepository(seed: false)
        ..receive(
          LikeNotification(
            id: 'like',
            receivedAt: testNow,
            actorId: 'sample-user-J',
            actorName: 'J',
            videoId: older.id,
            videoAuthorId: myAuthorId,
          ),
        );
      await _pumpTab(
        tester,
        notifications: notifications,
        neighborhood: neighborhood,
      );

      await _open(tester, 'J님이 내 영상을 좋아해요');

      expect(find.text('내 영상'), findsOneWidget);
      expect(find.text('먼저 올린 영상'), findsOneWidget);
    });

    testWidgets('댓글 알림은 내 영상과 그 영상의 댓글 창을 연다', (tester) async {
      final neighborhood = SampleNeighborhoodRepository();
      final video = await neighborhood.postVideo(
        place: samplePlace,
        filePath: '/a.mp4',
        length: const Duration(seconds: 3),
        caption: '내 영상 설명',
        now: testNow,
      );
      final comments = SampleCommentRepository(seed: false)
        ..receive(
          videoId: video.id,
          authorId: 'sample-user-민',
          author: '민',
          text: '여기 어디예요?',
          now: testNow,
        );
      final notifications = SampleNotificationRepository(seed: false)
        ..receive(
          CommentNotification(
            id: 'comment',
            receivedAt: testNow,
            actorId: 'sample-user-민',
            actorName: '민',
            videoId: video.id,
            videoAuthorId: myAuthorId,
            text: '여기 어디예요?',
          ),
        );
      await _pumpTab(
        tester,
        notifications: notifications,
        neighborhood: neighborhood,
        comments: comments,
      );

      await _open(tester, '민님이 내 영상에 댓글을 달았어요');

      expect(find.text('내 영상'), findsOneWidget);
      expect(find.text('댓글 1'), findsOneWidget);
      // 알림 탭의 글은 덮였고, 댓글 창에 댓글이 보인다.
      expect(find.text('여기 어디예요?'), findsWidgets);
    });
  });
}
