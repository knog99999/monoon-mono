import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/usecases/notifications.dart';

// 알림 탭에 필요한 유스케이스. 실제 구현은 `app/di`가, 테스트에서는 가짜 저장소가 연결한다.

/// 받은 알림을 지켜본다.
final watchNotificationsProvider = Provider<WatchNotifications>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 아직 읽지 않은 알림의 수를 지켜본다.
final watchUnreadNotificationCountProvider =
    Provider<WatchUnreadNotificationCount>(
      (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
    );

/// 받은 알림을 모두 읽은 것으로 친다.
final markNotificationsReadProvider = Provider<MarkNotificationsRead>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);
