import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_notification_repository.dart';
import 'package:monoon/domain/entities/app_notification.dart';
import 'package:monoon/domain/usecases/notifications.dart';

void main() {
  final now = DateTime(2026, 11, 18, 12);

  NeighborNotification neighbor(String id, {bool read = false}) =>
      NeighborNotification(
        id: id,
        receivedAt: now,
        read: read,
        actorId: 'user-$id',
        actorName: id,
      );

  test('읽지 않은 알림의 수를 세고, 모두 읽으면 0이 된다', () async {
    final repository = SampleNotificationRepository(seed: false)
      ..receive(neighbor('a', read: true))
      ..receive(neighbor('b'))
      ..receive(neighbor('c'));
    final count = WatchUnreadNotificationCount(repository);

    expect(await count().first, 2);

    await MarkNotificationsRead(repository)();

    expect(await count().first, 0);
    expect(await WatchNotifications(repository)().first, hasLength(3));
  });

  test('읽은 것으로 바꿔도 알림의 내용은 그대로다', () {
    final comment = CommentNotification(
      id: 'c',
      receivedAt: now,
      actorId: 'x',
      actorName: '가',
      videoId: 'v',
      videoAuthorId: 'me',
      text: '좋아요',
    ).markRead();

    expect(comment.read, isTrue);
    expect(comment.text, '좋아요');
    expect(comment.videoId, 'v');
    expect(comment.actorName, '가');
  });
}
