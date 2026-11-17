import 'dart:math' as math;

import '../widgets/hex_geometry.dart';

/// 칸에 올라온 영상 하나를 지도에서 보여주는 데 필요한 정보.
class CellPost {
  const CellPost({required this.caption, required this.likes});

  /// 한 줄 설명.
  final String caption;
  final int likes;
}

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

  /// 떠오르는 글로 보여줄 영상. 최신순이다.
  final List<CellPost> posts;

  /// 칸의 뜨거운 정도. 가장 좋아요가 많은 영상의 좋아요 수다.
  int get heat => posts.fold(0, (best, post) => math.max(best, post.likes));
}

/// 내 칸과 그 둘레의 칸들. 가운데가 내 칸이다.
class Neighborhood {
  const Neighborhood({required this.areaName, required this.cells});

  /// 화면 위쪽에 보여줄 동네 이름.
  final String areaName;

  /// 내 칸을 기준으로 한 자리별 칸. 자리에 칸이 없을 수도 있다.
  final Map<HexOffset, MapCell> cells;
}
