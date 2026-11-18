import 'package:monoon/domain/entities/app_notification.dart';

/// 내가 받은 알림을 들고 있다.
abstract class NotificationRepository {
  /// 받은 알림. 최근에 받은 것이 앞에 온다.
  ///
  /// 지켜보기 시작하면 지금 값을 먼저 내고, 알림을 받거나 읽을 때마다 새 값을 낸다.
  Stream<List<AppNotification>> watch();

  /// 지금까지 받은 알림을 모두 읽은 것으로 친다.
  Future<void> markAllRead();
}
