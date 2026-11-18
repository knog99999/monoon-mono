import 'package:flutter/foundation.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/entities/video_post.dart';

/// 나를 가리키는 값. 로그인을 붙이기 전까지 쓴다.
const String myAuthorId = 'me';

/// 내 닉네임. 로그인을 붙이기 전까지 쓴다.
const String myAuthorName = '나';

/// 지도에 보여줄 동네를 들고 있다. 내가 영상을 올리면 내 칸에 더한다.
///
/// 서버를 붙이기 전이라 앱을 실행하는 동안에만 유지된다.
class NeighborhoodStore extends ChangeNotifier {
  NeighborhoodStore(Neighborhood base) : _base = base {
    _neighborhood = _build();
  }

  /// 받아 온 동네. 내가 올린 영상은 들어 있지 않다.
  Neighborhood _base;

  /// 내가 올린 영상. 최근에 올린 것이 앞에 온다.
  final List<VideoPost> _mine = [];

  late Neighborhood _neighborhood;
  int _nextLocalId = 0;

  /// 받아 온 동네에 내가 올린 영상을 더한 것.
  Neighborhood get neighborhood => _neighborhood;

  /// 내가 지금 있는 칸. 영상을 올리면 여기에 올라간다.
  MapCell get myCell => _neighborhood.cells[HexOffset.center]!;

  /// 내가 지금 있는 곳. 영상을 찍는 순간에 이것을 적어 두었다가 올릴 때 넘긴다.
  MyPlace get myPlace => MyPlace(
    cellId: myCell.id,
    cellName: myCell.name,
    areaName: _base.areaName,
  );

  /// 내가 있는 칸이 바뀌어 새로 받아 온 동네로 바꾼다.
  ///
  /// 이전 칸에서 올린 내 영상은 그 칸의 영상으로 남는다. 새 동네의 내 칸에는
  /// 보이지 않고, 내 영상을 모아 볼 때만 보인다.
  void show(Neighborhood base) {
    _base = base;
    _neighborhood = _build();
    notifyListeners();
  }

  /// 찍은 영상을 찍은 곳([place])의 칸에 올린다.
  ///
  /// 찍은 뒤에 내 칸이 바뀌었으면 지금 보이는 내 칸에는 들어가지 않는다.
  VideoPost addMyVideo({
    required MyPlace place,
    required String filePath,
    required Duration length,
    required String caption,
    DateTime? now,
  }) {
    final video = VideoPost(
      id: 'local-video-${_nextLocalId++}',
      authorId: myAuthorId,
      author: myAuthorName,
      caption: caption,
      postedAt: now ?? DateTime.now(),
      likes: 0,
      cellId: place.cellId,
      areaName: place.areaName,
      length: length,
      filePath: filePath,
    );
    _mine.insert(0, video);
    _neighborhood = _build();
    notifyListeners();
    return video;
  }

  Neighborhood _build() {
    if (_mine.isEmpty) return _base;

    final cell = _base.cells[HexOffset.center]!;
    final here = [
      for (final video in _mine)
        if (video.cellId == cell.id) video,
    ];
    final elsewhere = [
      for (final video in _mine)
        if (video.cellId != cell.id) video,
    ];
    return Neighborhood(
      areaName: _base.areaName,
      elsewhere: [..._base.elsewhere, ...elsewhere],
      cells: {
        ..._base.cells,
        HexOffset.center: MapCell(
          id: cell.id,
          name: cell.name,
          videoCount: cell.videoCount + here.length,
          posts: [...here, ...cell.posts],
        ),
      },
    );
  }
}
