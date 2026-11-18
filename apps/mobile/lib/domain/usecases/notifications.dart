import 'package:monoon/domain/entities/app_notification.dart';
import 'package:monoon/domain/repositories/notification_repository.dart';

/// 받은 알림을 지켜본다. 최근에 받은 것이 앞에 온다.
class WatchNotifications {
  const WatchNotifications(this._notifications);

  final NotificationRepository _notifications;

  Stream<List<AppNotification>> call() => _notifications.watch();
}

/// 아직 읽지 않은 알림의 수를 지켜본다. 하단 바의 알림 점에 쓴다.
class WatchUnreadNotificationCount {
  const WatchUnreadNotificationCount(this._notifications);

  final NotificationRepository _notifications;

  Stream<int> call() => _notifications.watch().map(
    (notifications) => notifications.where((n) => !n.read).length,
  );
}

/// 지금까지 받은 알림을 모두 읽은 것으로 친다. 알림 탭을 열 때 부른다.
class MarkNotificationsRead {
  const MarkNotificationsRead(this._notifications);

  final NotificationRepository _notifications;

  Future<void> call() => _notifications.markAllRead();
}
