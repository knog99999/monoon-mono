import 'package:monoon/domain/entities/neighbor.dart';
import 'package:monoon/domain/entities/story.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/domain/repositories/neighbor_repository.dart';
import 'package:monoon/domain/repositories/neighborhood_repository.dart';

/// 내 이웃을 지켜본다.
class WatchNeighbors {
  const WatchNeighbors(this._neighbors);

  final NeighborRepository _neighbors;

  Stream<List<Neighbor>> call() => _neighbors.watch();
}

/// 한 사람과 나의 관계를 지켜본다.
class WatchNeighborStatus {
  const WatchNeighborStatus(this._neighbors);

  final NeighborRepository _neighbors;

  Stream<NeighborStatus> call(String authorId) =>
      _neighbors.watchStatus(authorId);
}

/// 영상을 올린 사람을 이웃으로 추가한다. 나 자신은 추가하지 않는다.
class AddNeighbor {
  const AddNeighbor(this._neighbors);

  final NeighborRepository _neighbors;

  Future<void> call(VideoPost video) =>
      _neighbors.add(authorId: video.authorId, name: video.author);
}

/// 이웃에서 뺀다.
class RemoveNeighbor {
  const RemoveNeighbor(this._neighbors);

  final NeighborRepository _neighbors;

  Future<void> call(String authorId) => _neighbors.remove(authorId);
}

/// 이웃이 최근 24시간 안에 올린 영상을 최신순으로 지켜본다. 이웃이 바뀌면 다시 모은다.
class WatchNeighborFeed {
  const WatchNeighborFeed({
    required this.neighbors,
    required this.neighborhood,
  });

  final NeighborRepository neighbors;
  final NeighborhoodRepository neighborhood;

  Stream<List<VideoPost>> call() => neighbors.watch().asyncMap((list) async {
    final videos = [
      for (final neighbor in list)
        ...await neighborhood.recentBy(neighbor.authorId),
    ];
    return videos..sort((a, b) => b.postedAt.compareTo(a.postedAt));
  });
}

/// 한 사람이 최근 24시간 안에 올린 영상을 이어서 볼 수 있게 묶는다.
///
/// 올린 순서대로 놓고, [videoId]가 있으면 그 영상부터, 없으면 가장 최근 영상부터 보여준다.
/// 영상이 없으면 null이다.
class OpenPerson {
  const OpenPerson(this._neighborhood);

  final NeighborhoodRepository _neighborhood;

  Future<Story?> call(String authorId, {String? videoId}) async {
    final videos = [...await _neighborhood.recentBy(authorId)]
      ..sort((a, b) => a.postedAt.compareTo(b.postedAt));
    if (videos.isEmpty) return null;

    final index = videos.indexWhere((video) => video.id == videoId);
    return Story(
      videos: videos,
      entryIndex: index >= 0 ? index : videos.length - 1,
    );
  }
}
