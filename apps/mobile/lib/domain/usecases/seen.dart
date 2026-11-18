import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/domain/repositories/seen_repository.dart';

/// 영상을 본 것으로 기록한다.
class MarkSeen {
  const MarkSeen(this._seen);

  final SeenRepository _seen;

  void call(VideoPost video) => _seen.markSeen(video.id);
}
