import 'dart:async';

import 'package:monoon/core/utils/watch_stream.dart';
import 'package:monoon/domain/entities/app_notification.dart';
import 'package:monoon/domain/repositories/notification_repository.dart';

/// 받은 알림을 앱을 실행하는 동안만 기억한다. 서버를 붙이기 전까지 쓴다.
///
/// 처음에는 나를 이웃으로 추가해 둔 예시 사용자('수', 'J', '민')의 이웃 추가 알림과
/// 핫한 칸('한강공원') 알림이 있다. 좋아요와 댓글 알림은 내가 영상을 올리면
/// [SampleReactions](sample_reactions.dart)가 보낸다.
class SampleNotificationRepository implements NotificationRepository {
  /// [seed]가 거짓이면 알림 없이 시작한다. 테스트에서 쓴다.
  SampleNotificationRepository({bool seed = true, DateTime? now}) {
    if (seed) _seedFromSamples(now ?? DateTime.now());
  }

  /// 받은 알림. 최근에 받은 것이 앞에 온다.
  final List<AppNotification> _items = [];
  final _changes = StreamController<void>.broadcast(sync: true);

  void _seedFromSamples(DateTime now) {
    DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));
    _items.addAll([
      NeighborNotification(
        id: 'sample-notification-0',
        receivedAt: ago(18),
        actorId: 'sample-user-민',
        actorName: '민',
      ),
      HotCellNotification(
        id: 'sample-notification-1',
        receivedAt: ago(52),
        cellId: 'sample-se',
        cellName: '한강공원',
      ),
      NeighborNotification(
        id: 'sample-notification-2',
        receivedAt: ago(3 * 60),
        read: true,
        actorId: 'sample-user-J',
        actorName: 'J',
      ),
      NeighborNotification(
        id: 'sample-notification-3',
        receivedAt: ago(9 * 60),
        read: true,
        actorId: 'sample-user-수',
        actorName: '수',
      ),
    ]);
  }

  @override
  Stream<List<AppNotification>> watch() =>
      watchWithCurrent(() => List.unmodifiable(_items), _changes.stream);

  @override
  Future<void> markAllRead() async {
    if (_items.every((n) => n.read)) return;
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].markRead();
    }
    _changes.add(null);
  }

  /// 알림을 받는다. 서버를 붙이기 전에 예시 사용자의 반응을 흉내 낼 때 쓴다.
  void receive(AppNotification notification) {
    _items.insert(0, notification);
    _changes.add(null);
  }
}
