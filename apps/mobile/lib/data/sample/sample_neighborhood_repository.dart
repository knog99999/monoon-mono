import 'dart:async';

import 'package:monoon/core/utils/watch_stream.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/domain/repositories/neighborhood_repository.dart';

/// 나를 가리키는 값. 로그인을 붙이기 전까지 쓴다.
const String myAuthorId = 'me';

/// 내 닉네임. 로그인을 붙이기 전까지 쓴다.
const String myAuthorName = '나';

/// 예시 동네에 내가 올린 영상을 더해 보여준다. 서버를 붙이기 전까지 쓴다.
///
/// 내가 올린 영상은 앱을 실행하는 동안에만 남는다.
class SampleNeighborhoodRepository implements NeighborhoodRepository {
  /// [around]는 내가 있는 곳을 가운데 둔 예시 동네를 만든다. 테스트에서 바꿔 끼운다.
  SampleNeighborhoodRepository({Neighborhood Function(MyPlace place)? around})
    : _around = around ?? sampleNeighborhoodAt;

  final Neighborhood Function(MyPlace place) _around;

  /// 내가 있는 곳. 칸 하나나 한 사람의 영상은 이곳의 동네에서 찾는다.
  ///
  /// 예시 데이터는 내 둘레의 칸만 있어서, 서버처럼 칸 번호만으로 아무 칸이나 찾을 수는 없다.
  /// 그래서 내가 있는 곳을 알 때마다 [remember]로 알려 받는다.
  MyPlace _lastPlace = samplePlace;

  /// 내가 있는 곳을 알려 준다. 위치를 확인할 때마다 부른다.
  ///
  /// 지도를 열지 않고 칸의 영상으로 바로 들어와도 내 칸을 찾을 수 있게 한다.
  /// 서버를 붙이면 칸 번호만으로 칸을 찾으므로 필요 없어진다.
  void remember(MyPlace place) => _lastPlace = place;

  /// 내가 올린 영상. 최근에 올린 것이 앞에 온다.
  final List<VideoPost> _mine = [];

  final _changes = StreamController<void>.broadcast(sync: true);
  final _posted = StreamController<VideoPost>.broadcast();
  int _nextLocalId = 0;

  /// 내가 올린 영상. 올릴 때마다 하나씩 낸다.
  ///
  /// 서버를 붙이기 전에 예시 사용자의 반응을 흉내 낼 때 쓴다([SampleReactions](sample_reactions.dart)).
  Stream<VideoPost> get posted => _posted.stream;

  @override
  Stream<Neighborhood> watchAround(MyPlace place) {
    remember(place);
    return watchWithCurrent(() => _withMine(_around(place)), _changes.stream);
  }

  Neighborhood get _current => _withMine(_around(_lastPlace));

  @override
  Future<MapCell?> cell(String cellId) async {
    for (final cell in _current.cells.values) {
      if (cell.id == cellId) return cell;
    }
    return null;
  }

  @override
  Future<List<VideoPost>> recentBy(String authorId) async =>
      _current.recentBy(authorId).toList();

  @override
  Future<VideoPost> postVideo({
    required MyPlace place,
    required String filePath,
    required Duration length,
    required String caption,
    PlaceTag? tag,
    DateTime? now,
  }) async {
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
      place: tag,
    );
    _mine.insert(0, video);
    _changes.add(null);
    _posted.add(video);
    return video;
  }

  /// 다른 사람이 내 영상 [videoId]에 누른 좋아요를 하나 더한다.
  ///
  /// 서버를 붙이기 전에 예시 사용자의 반응을 흉내 낼 때 쓴다. 내 영상이 아니면 아무것도 하지 않는다.
  void receiveLike(String videoId) {
    final index = _mine.indexWhere((video) => video.id == videoId);
    if (index < 0) return;
    final video = _mine[index];
    _mine[index] = VideoPost(
      id: video.id,
      authorId: video.authorId,
      author: video.author,
      caption: video.caption,
      postedAt: video.postedAt,
      likes: video.likes + 1,
      cellId: video.cellId,
      areaName: video.areaName,
      length: video.length,
      filePath: video.filePath,
      videoUrl: video.videoUrl,
      place: video.place,
    );
    _changes.add(null);
  }

  /// 받아 온 동네에 내가 올린 영상을 더한다.
  ///
  /// 지금 내 칸에서 올린 영상은 내 칸의 맨 앞에 넣는다. 다른 칸에서 올린 영상은
  /// 그 칸의 영상으로 남아 내 칸에는 보이지 않고, 한 사람의 영상을 모아 볼 때만 보인다.
  Neighborhood _withMine(Neighborhood base) {
    if (_mine.isEmpty) return base;

    final cell = base.cells[HexOffset.center]!;
    final here = [
      for (final video in _mine)
        if (video.cellId == cell.id) video,
    ];
    final elsewhere = [
      for (final video in _mine)
        if (video.cellId != cell.id) video,
    ];
    return Neighborhood(
      areaName: base.areaName,
      elsewhere: [...base.elsewhere, ...elsewhere],
      cells: {
        ...base.cells,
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
