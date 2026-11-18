import 'dart:async';

import 'package:monoon/data/sample/sample_comment_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/data/sample/sample_notification_repository.dart';
import 'package:monoon/domain/entities/app_notification.dart';
import 'package:monoon/domain/entities/video_post.dart';

/// 내가 영상을 올리면, 잠시 뒤 예시 사용자가 그 영상에 좋아요와 댓글을 달고 알림을 보낸다.
///
/// 서버를 붙이기 전에 알림이 오는 흐름을 보여주려고 쓴다. 서버를 붙이면 지운다.
/// [delay] 뒤에 'J'가 좋아요를 누르고, 그만큼 더 지나 '민'이 댓글을 단다.
class SampleReactions {
  SampleReactions({
    required this._neighborhood,
    required this._comments,
    required this._notifications,
    this.delay = const Duration(seconds: 6),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SampleNeighborhoodRepository _neighborhood;
  final SampleCommentRepository _comments;
  final SampleNotificationRepository _notifications;
  final DateTime Function() _clock;

  /// 영상을 올린 뒤 첫 반응까지 걸리는 시간.
  final Duration delay;

  StreamSubscription<VideoPost>? _subscription;
  final List<Timer> _timers = [];
  int _nextId = 0;

  /// 내가 올리는 영상을 지켜보기 시작한다.
  void start() {
    _subscription ??= _neighborhood.posted.listen(_reactTo);
  }

  /// 지켜보기를 그만두고 아직 오지 않은 반응도 버린다.
  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _reactTo(VideoPost video) {
    _timers
      ..add(Timer(delay, () => _like(video)))
      ..add(Timer(delay * 2, () => _comment(video)));
  }

  void _like(VideoPost video) {
    _neighborhood.receiveLike(video.id);
    _notifications.receive(
      LikeNotification(
        id: 'reaction-${_nextId++}',
        receivedAt: _clock(),
        actorId: 'sample-user-J',
        actorName: 'J',
        videoId: video.id,
        videoAuthorId: video.authorId,
      ),
    );
  }

  void _comment(VideoPost video) {
    const text = '오 여기 어디예요? 저도 가볼래요';
    final now = _clock();
    _comments.receive(
      videoId: video.id,
      authorId: 'sample-user-민',
      author: '민',
      text: text,
      now: now,
    );
    _notifications.receive(
      CommentNotification(
        id: 'reaction-${_nextId++}',
        receivedAt: now,
        actorId: 'sample-user-민',
        actorName: '민',
        videoId: video.id,
        videoAuthorId: video.authorId,
        text: text,
      ),
    );
  }
}
