import 'package:meta/meta.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/story.dart';
import 'package:monoon/domain/repositories/like_repository.dart';
import 'package:monoon/domain/repositories/neighborhood_repository.dart';
import 'package:monoon/domain/repositories/seen_repository.dart';

/// 연 칸과, 그 칸에서 보여줄 사람들.
@immutable
class OpenedCell {
  const OpenedCell({required this.cell, required this.stories});

  final MapCell cell;

  /// 위아래로 넘겨 볼 사람별 영상 묶음. 재생할 순서대로다.
  final List<Story> stories;
}

/// 칸을 열 때 보여줄 사람들과 그 순서를 정한다.
///
/// 아직 안 본 영상이 있는 사람이 먼저이고, 그 안에서는 최근에 올린 사람과 뜨거운 사람이 번갈아 온다.
/// 여는 순간의 본 기록과 좋아요로 정하므로, 다시 열면 그사이에 본 영상이 뒤로 간다.
/// 규칙의 정본은 `docs/function-spec/viewing.md`의 재생 순서다.
class OpenCell {
  const OpenCell({
    required this.neighborhood,
    required this.likes,
    required this.seen,
  });

  final NeighborhoodRepository neighborhood;
  final LikeRepository likes;
  final SeenRepository seen;

  /// [cellId] 칸을 연다. 모르는 칸이면 null이다.
  Future<OpenedCell?> call(String cellId, {required DateTime now}) async {
    final cell = await neighborhood.cell(cellId);
    if (cell == null) return null;

    final myLikes = await likes.watch().first;
    final recent = {
      for (final authorId in {for (final post in cell.posts) post.authorId})
        authorId: await neighborhood.recentBy(authorId),
    };

    return OpenedCell(
      cell: cell,
      stories: storiesOfCell(
        cellVideos: cell.posts,
        recentBy: (authorId) => recent[authorId] ?? const [],
        likesOf: myLikes.likesOf,
        now: now,
        isSeen: (video) => seen.hasSeen(video.id),
      ),
    );
  }
}
