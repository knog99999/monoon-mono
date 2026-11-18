import 'package:meta/meta.dart';
import 'package:monoon/domain/entities/video_post.dart';

/// 내가 좋아요를 누른 영상들.
///
/// 영상의 좋아요 수는 서버가 센 값이라 내가 방금 누른 것이 빠져 있을 수 있다.
/// 그래서 화면에 보여줄 수는 [likesOf]로 내가 누른 것까지 더해 구한다.
@immutable
class MyLikes {
  const MyLikes([Set<String> ids = const {}]) : _ids = ids;

  final Set<String> _ids;

  bool isLiked(VideoPost video) => _ids.contains(video.id);

  /// 내가 누른 좋아요까지 반영한 좋아요 수.
  int likesOf(VideoPost video) => video.likes + (isLiked(video) ? 1 : 0);

  /// [videoId]의 좋아요를 누르거나 취소한 결과.
  MyLikes toggled(String videoId) => MyLikes(
    _ids.contains(videoId) ? ({..._ids}..remove(videoId)) : {..._ids, videoId},
  );

  @override
  bool operator ==(Object other) =>
      other is MyLikes &&
      other._ids.length == _ids.length &&
      other._ids.containsAll(_ids);

  @override
  int get hashCode => Object.hashAllUnordered(_ids);
}
