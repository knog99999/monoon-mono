import 'dart:async';

import 'package:monoon/core/utils/watch_stream.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/domain/entities/comment.dart';
import 'package:monoon/domain/repositories/comment_repository.dart';

/// 예시 영상에 붙어 있는 댓글. 영상 설명 → (닉네임, 댓글, 몇 분 전, 좋아요 수).
const _seeds = <String, List<(String, String, int, int)>>{
  '편의점 앞 고양이 또 왔어요': [
    ('결', '저도 아까 봤어요 치즈냥이죠?', 9, 3),
    ('수', '이름 지어줘야 할 듯', 6, 1),
  ],
  '퇴근길 하늘 좀 보세요': [('민', '오늘 하늘 진짜 예뻤어요', 20, 2)],
  '7시 한강 러닝 같이 하실 분': [
    ('태', '저 갈게요! 어디서 모여요?', 30, 4),
    ('J', '반포 쪽 편의점 앞이요', 28, 2),
    ('채', '다음엔 저도요', 12, 0),
  ],
  '노을 지금 미쳤어요': [('강', '건너편에서도 보여요', 5, 1)],
  '놀이터에 버스킹 왔어요': [('봄', '노래 좋네요', 40, 0)],
};

/// 댓글을 앱을 실행하는 동안만 기억한다. 서버를 붙이기 전까지 쓴다.
///
/// 몇몇 예시 영상에는 처음부터 댓글이 달려 있다.
class SampleCommentRepository implements CommentRepository {
  /// [seed]가 거짓이면 예시 댓글 없이 시작한다. 테스트에서 쓴다.
  SampleCommentRepository({bool seed = true, DateTime? now}) {
    if (seed) _seedFromSamples(now ?? DateTime.now());
  }

  final Map<String, List<_Stored>> _byVideo = {};
  final Set<String> _likedByMe = {};
  final _changes = StreamController<void>.broadcast(sync: true);
  int _nextId = 0;

  void _seedFromSamples(DateTime now) {
    final videos = [
      for (final cell in sampleNeighborhood.cells.values) ...cell.posts,
      ...sampleNeighborhood.elsewhere,
    ];
    for (final video in videos) {
      final seeds = _seeds[video.caption];
      if (seeds == null) continue;
      _byVideo[video.id] = [
        for (final (author, text, minutesAgo, likes) in seeds)
          _Stored(
            id: 'sample-comment-${_nextId++}',
            videoId: video.id,
            authorId: 'sample-user-$author',
            author: author,
            text: text,
            postedAt: now.subtract(Duration(minutes: minutesAgo)),
            likes: likes,
          ),
      ];
    }
  }

  @override
  Stream<List<Comment>> watch(String videoId) =>
      watchWithCurrent(() => _commentsOf(videoId), _changes.stream);

  List<Comment> _commentsOf(String videoId) {
    final stored = [...?_byVideo[videoId]]
      ..sort((a, b) => a.postedAt.compareTo(b.postedAt));
    return [for (final comment in stored) _toComment(comment)];
  }

  Comment _toComment(_Stored stored) {
    final liked = _likedByMe.contains(stored.id);
    return Comment(
      id: stored.id,
      videoId: stored.videoId,
      authorId: stored.authorId,
      author: stored.author,
      text: stored.text,
      postedAt: stored.postedAt,
      likes: stored.likes + (liked ? 1 : 0),
      likedByMe: liked,
      mine: stored.authorId == myAuthorId,
    );
  }

  @override
  Future<Comment> add({
    required String videoId,
    required String text,
    DateTime? now,
  }) async {
    final stored = _Stored(
      id: 'local-comment-${_nextId++}',
      videoId: videoId,
      authorId: myAuthorId,
      author: myAuthorName,
      text: text,
      postedAt: now ?? DateTime.now(),
      likes: 0,
    );
    _byVideo.putIfAbsent(videoId, () => []).add(stored);
    _changes.add(null);
    return _toComment(stored);
  }

  /// 다른 사람이 [videoId]에 단 댓글을 받는다.
  ///
  /// 서버를 붙이기 전에 예시 사용자의 반응을 흉내 낼 때 쓴다([SampleReactions](sample_reactions.dart)).
  Comment receive({
    required String videoId,
    required String authorId,
    required String author,
    required String text,
    required DateTime now,
  }) {
    final stored = _Stored(
      id: 'sample-comment-${_nextId++}',
      videoId: videoId,
      authorId: authorId,
      author: author,
      text: text,
      postedAt: now,
      likes: 0,
    );
    _byVideo.putIfAbsent(videoId, () => []).add(stored);
    _changes.add(null);
    return _toComment(stored);
  }

  @override
  Future<void> delete(String commentId) async {
    for (final comments in _byVideo.values) {
      comments.removeWhere(
        (comment) => comment.id == commentId && comment.authorId == myAuthorId,
      );
    }
    _likedByMe.remove(commentId);
    _changes.add(null);
  }

  @override
  Future<void> toggleLike(String commentId) async {
    if (!_likedByMe.remove(commentId)) _likedByMe.add(commentId);
    _changes.add(null);
  }
}

/// 저장해 둔 댓글. 좋아요 수는 다른 사람이 누른 것만 센다.
class _Stored {
  const _Stored({
    required this.id,
    required this.videoId,
    required this.authorId,
    required this.author,
    required this.text,
    required this.postedAt,
    required this.likes,
  });

  final String id;
  final String videoId;
  final String authorId;
  final String author;
  final String text;
  final DateTime postedAt;
  final int likes;
}
