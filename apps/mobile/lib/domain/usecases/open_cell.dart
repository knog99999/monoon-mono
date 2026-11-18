import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/domain/entities/story.dart';
import 'package:monoon/domain/repositories/seen_repository.dart';

/// 칸을 열 때 보여줄 사람들과 그 순서를 정한다.
///
/// 아직 안 본 영상이 있는 사람이 먼저이고, 그 안에서는 최근에 올린 사람과 뜨거운 사람이 번갈아 온다.
/// 규칙의 정본은 `docs/function-spec/viewing.md`의 재생 순서다.
class OpenCell {
  const OpenCell(this._seen);

  final SeenRepository _seen;

  List<Story> call({
    required MapCell cell,
    required Neighborhood neighborhood,
    required MyLikes likes,
    required DateTime now,
  }) => storiesOfCell(
    cellVideos: cell.posts,
    recentBy: neighborhood.recentBy,
    likesOf: likes.likesOf,
    now: now,
    isSeen: (video) => _seen.hasSeen(video.id),
  );
}
