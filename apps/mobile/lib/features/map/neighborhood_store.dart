import 'package:flutter/foundation.dart';

import '../video/model/video_post.dart';
import 'model/map_cell.dart';
import 'widgets/hex_geometry.dart';

/// 나를 가리키는 값. 로그인을 붙이기 전까지 쓴다.
const String myAuthorId = 'me';

/// 내 닉네임. 로그인을 붙이기 전까지 쓴다.
const String myAuthorName = '나';

/// 지도에 보여줄 동네를 들고 있다. 내가 영상을 올리면 내 칸에 더한다.
///
/// 서버를 붙이기 전이라 앱을 실행하는 동안에만 유지된다.
class NeighborhoodStore extends ChangeNotifier {
  NeighborhoodStore(this._neighborhood);

  Neighborhood _neighborhood;
  int _nextLocalId = 0;

  Neighborhood get neighborhood => _neighborhood;

  /// 내가 지금 있는 칸. 영상을 올리면 여기에 올라간다.
  MapCell get myCell => _neighborhood.cells[HexOffset.center]!;

  /// 방금 찍은 영상을 내 칸에 올린다.
  VideoPost addMyVideo({
    required String filePath,
    required Duration length,
    required String caption,
    DateTime? now,
  }) {
    final cell = myCell;
    final video = VideoPost(
      id: 'local-video-${_nextLocalId++}',
      authorId: myAuthorId,
      author: myAuthorName,
      caption: caption,
      postedAt: now ?? DateTime.now(),
      likes: 0,
      cellId: cell.id,
      areaName: _neighborhood.areaName,
      length: length,
      filePath: filePath,
    );

    _neighborhood = Neighborhood(
      areaName: _neighborhood.areaName,
      elsewhere: _neighborhood.elsewhere,
      cells: {
        ..._neighborhood.cells,
        HexOffset.center: MapCell(
          id: cell.id,
          name: cell.name,
          videoCount: cell.videoCount + 1,
          posts: [video, ...cell.posts],
        ),
      },
    );
    notifyListeners();
    return video;
  }
}
