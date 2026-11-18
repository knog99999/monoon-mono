/// 내가 받은 알림 하나.
///
/// 종류마다 누르면 가는 곳이 다르다. 규칙의 정본은 `docs/function-spec/social.md`의 "알림"이다.
/// Flutter의 `Notification`과 이름이 겹치지 않게 `AppNotification`이라 부른다.
sealed class AppNotification {
  const AppNotification({
    required this.id,
    required this.receivedAt,
    required this.read,
  });

  final String id;

  /// 알림을 받은 시각.
  final DateTime receivedAt;

  /// 읽었는지. 알림 탭을 열면 그때까지 받은 알림을 모두 읽은 것으로 친다.
  final bool read;

  /// 읽은 것으로 바꾼 알림.
  AppNotification markRead();
}

/// 누가 내 영상에 좋아요를 눌렀다.
final class LikeNotification extends AppNotification {
  const LikeNotification({
    required super.id,
    required super.receivedAt,
    super.read = false,
    required this.actorId,
    required this.actorName,
    required this.videoId,
    required this.videoAuthorId,
  });

  /// 좋아요를 누른 사람.
  final String actorId;
  final String actorName;

  /// 좋아요가 달린 영상과 그 영상을 올린 사람(나).
  final String videoId;
  final String videoAuthorId;

  @override
  LikeNotification markRead() => LikeNotification(
    id: id,
    receivedAt: receivedAt,
    read: true,
    actorId: actorId,
    actorName: actorName,
    videoId: videoId,
    videoAuthorId: videoAuthorId,
  );
}

/// 누가 내 영상에 댓글을 달았다.
final class CommentNotification extends AppNotification {
  const CommentNotification({
    required super.id,
    required super.receivedAt,
    super.read = false,
    required this.actorId,
    required this.actorName,
    required this.videoId,
    required this.videoAuthorId,
    required this.text,
  });

  /// 댓글을 단 사람.
  final String actorId;
  final String actorName;

  /// 댓글이 달린 영상과 그 영상을 올린 사람(나).
  final String videoId;
  final String videoAuthorId;

  /// 댓글 내용.
  final String text;

  @override
  CommentNotification markRead() => CommentNotification(
    id: id,
    receivedAt: receivedAt,
    read: true,
    actorId: actorId,
    actorName: actorName,
    videoId: videoId,
    videoAuthorId: videoAuthorId,
    text: text,
  );
}

/// 누가 나를 이웃으로 추가했다.
final class NeighborNotification extends AppNotification {
  const NeighborNotification({
    required super.id,
    required super.receivedAt,
    super.read = false,
    required this.actorId,
    required this.actorName,
  });

  /// 나를 이웃으로 추가한 사람.
  final String actorId;
  final String actorName;

  @override
  NeighborNotification markRead() => NeighborNotification(
    id: id,
    receivedAt: receivedAt,
    read: true,
    actorId: actorId,
    actorName: actorName,
  );
}

/// 내 칸 주변의 칸에 영상이 몰리고 있다.
final class HotCellNotification extends AppNotification {
  const HotCellNotification({
    required super.id,
    required super.receivedAt,
    super.read = false,
    required this.cellId,
    required this.cellName,
  });

  /// 핫한 칸.
  final String cellId;
  final String cellName;

  @override
  HotCellNotification markRead() => HotCellNotification(
    id: id,
    receivedAt: receivedAt,
    read: true,
    cellId: cellId,
    cellName: cellName,
  );
}
