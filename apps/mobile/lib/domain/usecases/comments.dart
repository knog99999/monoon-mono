import 'package:monoon/domain/entities/comment.dart';
import 'package:monoon/domain/repositories/comment_repository.dart';

/// 영상의 댓글을 지켜본다.
class WatchComments {
  const WatchComments(this._comments);

  final CommentRepository _comments;

  Stream<List<Comment>> call(String videoId) => _comments.watch(videoId);
}

/// 영상에 내 댓글을 단다.
///
/// 앞뒤 공백은 지운다. 공백만 있으면 달지 않고 null을 돌려준다.
class AddComment {
  const AddComment(this._comments);

  final CommentRepository _comments;

  Future<Comment?> call({
    required String videoId,
    required String text,
    DateTime? now,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    return _comments.add(videoId: videoId, text: trimmed, now: now);
  }
}

/// 내 댓글을 지운다. 내 댓글이 아니면 아무것도 하지 않는다.
class DeleteComment {
  const DeleteComment(this._comments);

  final CommentRepository _comments;

  Future<void> call(Comment comment) async {
    if (!comment.mine) return;
    await _comments.delete(comment.id);
  }
}

/// 댓글의 좋아요를 누르거나 취소한다.
class ToggleCommentLike {
  const ToggleCommentLike(this._comments);

  final CommentRepository _comments;

  Future<void> call(Comment comment) => _comments.toggleLike(comment.id);
}
