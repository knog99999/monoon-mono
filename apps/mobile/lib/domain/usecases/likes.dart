import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/domain/repositories/like_repository.dart';

/// 내가 누른 좋아요를 지켜본다.
class WatchMyLikes {
  const WatchMyLikes(this._likes);

  final LikeRepository _likes;

  Stream<MyLikes> call() => _likes.watch();
}

/// 영상의 좋아요를 누르거나 취소한다.
class ToggleLike {
  const ToggleLike(this._likes);

  final LikeRepository _likes;

  Future<void> call(VideoPost video) => _likes.toggle(video.id);
}
