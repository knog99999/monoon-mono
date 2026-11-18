import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/data/sample/sample_notification_repository.dart';
import 'package:monoon/domain/entities/app_notification.dart';

void main() {
  final now = DateTime(2026, 11, 18, 12);

  test('처음에는 나를 이웃으로 추가한 사람과 핫한 칸 알림이 최근 것부터 있다', () async {
    final repository = SampleNotificationRepository(now: now);
    final notifications = await repository.watch().first;

    expect(notifications, hasLength(4));
    final times = [for (final n in notifications) n.receivedAt];
    expect(times, [...times]..sort((a, b) => b.compareTo(a)));
    expect(
      notifications.whereType<NeighborNotification>().map((n) => n.actorName),
      ['민', 'J', '수'],
    );
    // 일부는 읽지 않은 채로 시작해, 하단 바에 점이 찍힌다.
    expect(notifications.where((n) => !n.read), isNotEmpty);
  });

  test('핫한 칸 알림은 예시 동네에 실제로 있는 칸을 가리킨다', () async {
    final repository = SampleNotificationRepository(now: now);
    final hot = (await repository.watch().first)
        .whereType<HotCellNotification>()
        .single;

    final cell = sampleNeighborhood.cells.values.singleWhere(
      (cell) => cell.id == hot.cellId,
    );
    expect(cell.name, hot.cellName);
  });

  test('모두 읽으면 읽지 않은 알림이 없어진다', () async {
    final repository = SampleNotificationRepository(now: now);

    await repository.markAllRead();

    expect((await repository.watch().first).every((n) => n.read), isTrue);
  });

  test('받은 알림은 맨 앞에 읽지 않은 채로 들어오고, 지켜보는 쪽에 바로 알린다', () async {
    final repository = SampleNotificationRepository(seed: false);
    final seen = <List<AppNotification>>[];
    final subscription = repository.watch().listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    repository
      ..receive(
        NeighborNotification(
          id: 'a',
          receivedAt: now,
          actorId: 'x',
          actorName: '가',
        ),
      )
      ..receive(
        HotCellNotification(
          id: 'b',
          receivedAt: now,
          cellId: 'c',
          cellName: '칸',
        ),
      );
    await pumpEventQueue();

    expect(seen.first, isEmpty);
    expect(seen.last.map((n) => n.id), ['b', 'a']);
    expect(seen.last.every((n) => !n.read), isTrue);
  });
}
