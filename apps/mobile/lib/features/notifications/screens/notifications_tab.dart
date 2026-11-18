import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monoon/core/navigation/routes.dart';
import 'package:monoon/core/utils/format_age.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/domain/entities/app_notification.dart';
import 'package:monoon/features/notifications/providers/notification_providers.dart';
import 'package:monoon/features/notifications/viewmodels/notification_state.dart';

/// 알림 탭. 받은 알림을 최근 것부터 보여주고, 누르면 그 영상이나 칸으로 간다.
///
/// 탭을 보고 있는 동안 받은 알림은 모두 읽은 것으로 치고, 탭을 떠나기 전까지는
/// 이번에 새로 본 알림을 바탕색으로 구분한다.
/// 규칙의 정본은 `docs/function-spec/social.md`의 "알림 탭"이다.
class NotificationsTab extends ConsumerStatefulWidget {
  const NotificationsTab({super.key, required this.active, this.now});

  /// 지금 이 탭을 보고 있는지. 하단 탭은 모두 미리 만들어 두므로 따로 알려 받는다.
  final bool active;

  /// 받은 시간을 계산할 기준 시각. 테스트에서 결과를 고정할 때 쓴다.
  final DateTime? now;

  @override
  ConsumerState<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends ConsumerState<NotificationsTab> {
  /// 이번에 탭을 보면서 처음 본 알림. 탭을 떠나면 비운다.
  final Set<String> _fresh = {};

  /// 읽음 처리를 이미 맡겨 두었는지. 같은 알림으로 여러 번 부르지 않게 한다.
  bool _marking = false;

  @override
  void didUpdateWidget(NotificationsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active && !widget.active) _fresh.clear();
  }

  /// 보고 있는 동안 읽지 않은 알림이 있으면 기억해 두고 읽은 것으로 친다.
  ///
  /// 알림 탭을 골라 두었어도, 알림에서 연 영상이나 다른 창이 위에 떠 있으면 목록이 보이지 않으므로
  /// 읽지 않는다. 위의 화면이 닫혀 이 화면이 다시 맨 위가 되면 그때 읽는다.
  void _markSeen(List<AppNotification> notifications) {
    final visible = widget.active && (ModalRoute.isCurrentOf(context) ?? true);
    if (!visible || _marking) return;
    final unread = [
      for (final n in notifications)
        if (!n.read) n.id,
    ];
    if (unread.isEmpty) return;
    _fresh.addAll(unread);
    _marking = true;
    // 그리는 도중에 저장소를 바꾸지 않도록, 이번 화면을 그린 뒤에 읽음 처리한다.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(markNotificationsReadProvider)();
      _marking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider).value ?? const [];
    _markSeen(notifications);

    if (notifications.isEmpty) return const _Empty();

    final now = widget.now ?? DateTime.now();
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text(
              '알림',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final notification = notifications[index];
            return _NotificationTile(
              notification: notification,
              fresh: _fresh.contains(notification.id),
              now: now,
            );
          },
        ),
      ],
    );
  }
}

/// 알림이 없을 때의 안내.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '아직 알림이 없어요',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              '내 영상에 좋아요나 댓글이 달리면 여기에 모여요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// 알림 하나. 왼쪽에 누가 했는지, 가운데에 무엇을 했는지와 받은 시간이 있다.
class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.fresh,
    required this.now,
  });

  final AppNotification notification;

  /// 이번에 처음 본 알림인지. 바탕색으로 구분한다.
  final bool fresh;
  final DateTime now;

  /// 누르면 가는 곳.
  String get _route => switch (notification) {
    LikeNotification(:final videoAuthorId, :final videoId) => Routes.person(
      videoAuthorId,
      videoId: videoId,
    ),
    CommentNotification(:final videoAuthorId, :final videoId) => Routes.person(
      videoAuthorId,
      videoId: videoId,
      showComments: true,
    ),
    // 프로필 화면이 생기기 전에는 그 사람의 최근 24시간 영상을 연다.
    NeighborNotification(:final actorId) => Routes.person(actorId),
    HotCellNotification(:final cellId) => Routes.cell(cellId),
  };

  /// 누가 무엇을 했는지.
  String get _message => switch (notification) {
    LikeNotification(:final actorName) => '$actorName님이 내 영상을 좋아해요',
    CommentNotification(:final actorName) => '$actorName님이 내 영상에 댓글을 달았어요',
    NeighborNotification(:final actorName) => '$actorName님이 나를 이웃으로 추가했어요',
    HotCellNotification(:final cellName) => '$cellName 칸에 영상이 몰리고 있어요',
  };

  /// 덧붙이는 내용. 댓글 알림이면 댓글이다.
  String? get _detail => switch (notification) {
    CommentNotification(:final text) => text,
    HotCellNotification() => '내 칸 주변에서 지금 가장 뜨거운 칸이에요',
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = MonoonColors.of(context).accent;
    final detail = _detail;
    final age = formatAge(notification.receivedAt, now: now);

    void open() => unawaited(context.push(_route));

    // 하위 요소의 접근성 정보를 빼고 한 문장으로 읽히게 하므로,
    // 화면 낭독이 실행할 동작을 여기에 직접 연결해야 한다.
    return Semantics(
      button: true,
      label: [if (fresh) '새 알림', _message, ?detail, age].join(', '),
      excludeSemantics: true,
      onTap: open,
      child: Material(
        color: fresh ? accent.withValues(alpha: 0.08) : Colors.transparent,
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Badge(notification: notification),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _message,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (detail != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        age,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 알림의 왼쪽 그림. 사람이 한 일이면 그 사람의 아바타에 종류 표시를 붙이고,
/// 칸 알림이면 칸 모양을 그린다.
class _Badge extends StatelessWidget {
  const _Badge({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = MonoonColors.of(context).accent;

    final (String? actorName, MonoonIcons icon) = switch (notification) {
      LikeNotification(:final actorName) => (actorName, MonoonIcons.heartFill),
      CommentNotification(:final actorName) => (actorName, MonoonIcons.chat),
      NeighborNotification(:final actorName) => (
        actorName,
        MonoonIcons.userAdd,
      ),
      HotCellNotification() => (null, MonoonIcons.hexagon),
    };

    if (actorName == null) {
      return CircleAvatar(
        radius: 20,
        backgroundColor: accent.withValues(alpha: 0.14),
        child: MonoonIcon(icon, size: 22, color: accent),
      );
    }

    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFFE7E7EB),
            child: Text(
              actorName.characters.first,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: MonoonIcon(icon, size: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
