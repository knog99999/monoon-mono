import 'package:meta/meta.dart';

/// 영상에 단 글. 답글 없이 한 줄로 쌓인다.
///
/// 규칙의 정본은 `docs/function-spec/viewing.md`의 "댓글"이다.
@immutable
class Comment {
  const Comment({
    required this.id,
    required this.videoId,
    required this.authorId,
    required this.author,
    required this.text,
    required this.postedAt,
    required this.likes,
    required this.likedByMe,
    required this.mine,
  });

  final String id;

  /// 댓글을 단 영상.
  final String videoId;

  final String authorId;

  /// 단 사람의 닉네임.
  final String author;

  final String text;
  final DateTime postedAt;

  /// 내가 누른 것까지 반영한 좋아요 수.
  final int likes;

  /// 내가 좋아요를 눌렀는지.
  final bool likedByMe;

  /// 내가 단 댓글인지. 내 댓글만 지울 수 있다.
  final bool mine;
}
