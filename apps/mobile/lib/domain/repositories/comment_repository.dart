import 'package:monoon/domain/entities/comment.dart';

/// 영상의 댓글을 들고 있다.
abstract class CommentRepository {
  /// [videoId] 영상의 댓글. 먼저 단 것이 앞에 온다.
  /// 지켜보기 시작하면 지금 값을 먼저 내고, 댓글이나 좋아요가 바뀔 때마다 새 값을 낸다.
  Stream<List<Comment>> watch(String videoId);

  /// [videoId] 영상에 내 댓글을 단다.
  Future<Comment> add({
    required String videoId,
    required String text,
    DateTime? now,
  });

  /// 내 댓글을 지운다.
  Future<void> delete(String commentId);

  /// 댓글의 좋아요를 누르거나 취소한다.
  Future<void> toggleLike(String commentId);
}
