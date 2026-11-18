import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/entities/video_post.dart';

/// 지도에 보여줄 동네와 내가 올린 영상을 들고 있다.
abstract class NeighborhoodRepository {
  /// [place]를 가운데 둔 동네. 지켜보기 시작하면 지금 값을 먼저 내고,
  /// 내가 영상을 올려 동네가 바뀔 때마다 새 값을 낸다.
  ///
  /// 동네에는 최근 24시간 안에 올라온 영상과 내가 올린 영상이 함께 들어 있다.
  Stream<Neighborhood> watchAround(MyPlace place);

  /// 칸 하나와 그 칸에 최근 24시간 동안 올라온 영상. 모르는 칸이면 null이다.
  Future<MapCell?> cell(String cellId);

  /// 한 사람이 최근 24시간 안에 올린 영상. 다른 칸에서 올린 영상도 들어 있다.
  Future<List<VideoPost>> recentBy(String authorId);

  /// 찍은 영상을 찍은 곳([place])의 칸에 올린다. [tag]는 올린 사람이 붙인 장소다.
  ///
  /// 찍은 뒤에 내 칸이 바뀌었으면 지금 보이는 내 칸에는 들어가지 않는다.
  Future<VideoPost> postVideo({
    required MyPlace place,
    required String filePath,
    required Duration length,
    required String caption,
    PlaceTag? tag,
    DateTime? now,
  });
}
