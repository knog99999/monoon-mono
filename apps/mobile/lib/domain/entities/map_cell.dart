import 'dart:math' as math;

import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/video_post.dart';

/// 지도의 칸 하나.
class MapCell {
  const MapCell({
    required this.id,
    required this.name,
    required this.videoCount,
    required this.posts,
  });

  final String id;
  final String name;

  /// 최근 24시간 동안 이 칸에 올라온 영상 수.
  final int videoCount;

  /// 이 칸에서 받아 온 영상. 지도의 떠오르는 글과 영상 화면에 쓴다.
  final List<VideoPost> posts;

  /// 칸의 뜨거운 정도. 가장 좋아요가 많은 영상의 좋아요 수다.
  ///
  /// [likesOf]를 주면 내가 누른 좋아요까지 반영한다.
  int heat({int Function(VideoPost)? likesOf}) => posts.fold(
    0,
    (best, post) => math.max(best, likesOf?.call(post) ?? post.likes),
  );
}

/// 내 칸과 그 둘레의 칸들. 가운데가 내 칸이다.
class Neighborhood {
  const Neighborhood({
    required this.areaName,
    required this.cells,
    this.elsewhere = const [],
  });

  /// 화면 위쪽에 보여줄 동네 이름.
  final String areaName;

  /// 내 칸을 기준으로 한 자리별 칸. 자리에 칸이 없을 수도 있다.
  final Map<HexOffset, MapCell> cells;

  /// 이 칸들 밖에서 올라온 영상. 지도에는 보이지 않고,
  /// 영상 화면에서 한 사람의 영상을 모아 볼 때만 쓴다.
  final List<VideoPost> elsewhere;

  /// 어떤 사람이 최근 24시간에 올린 영상. 칸과 상관없이 모두 돌려준다.
  ///
  /// 서버를 붙이면 서버에 묻는 것으로 바꾼다.
  Iterable<VideoPost> recentBy(String authorId) => [
    for (final cell in cells.values) ...cell.posts,
    ...elsewhere,
  ].where((video) => video.authorId == authorId);
}
