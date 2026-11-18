import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/app_notification.dart';
import 'package:monoon/features/notifications/providers/notification_providers.dart';

/// 받은 알림. 최근에 받은 것이 앞에 온다.
final notificationsProvider = StreamProvider<List<AppNotification>>(
  (ref) => ref.watch(watchNotificationsProvider)(),
);

/// 아직 읽지 않은 알림의 수. 하단 바의 알림 점에 쓴다.
final unreadNotificationCountProvider = StreamProvider<int>(
  (ref) => ref.watch(watchUnreadNotificationCountProvider)(),
);
