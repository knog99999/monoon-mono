import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/domain/repositories/neighborhood_repository.dart';

/// 내가 있는 곳을 가운데 둔 동네를 지켜본다.
class WatchNeighborhood {
  const WatchNeighborhood(this._neighborhood);

  final NeighborhoodRepository _neighborhood;

  Stream<Neighborhood> call(MyPlace place) => _neighborhood.watchAround(place);
}

/// 찍은 영상을 찍은 곳의 칸에 올린다. 규칙의 정본은 `docs/function-spec/posting.md`다.
class PostVideo {
  const PostVideo(this._neighborhood);

  final NeighborhoodRepository _neighborhood;

  Future<VideoPost> call({
    required MyPlace place,
    required String filePath,
    required Duration length,
    required String caption,
    PlaceTag? tag,
    DateTime? now,
  }) => _neighborhood.postVideo(
    place: place,
    filePath: filePath,
    length: length,
    caption: caption,
    tag: tag,
    now: now,
  );
}
