import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/usecases/likes.dart';
import 'package:monoon/domain/usecases/neighborhood.dart';
import 'package:monoon/features/map/backdrop/map_view.dart';

// 지도에 필요한 유스케이스. 실제 구현은 `app/di`가, 테스트에서는 가짜 저장소가 연결한다.

/// 내가 있는 곳을 가운데 둔 동네를 지켜본다.
final mapWatchNeighborhoodProvider = Provider<WatchNeighborhood>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 칸의 테두리와 떠오르는 글에 반영할 내 좋아요를 지켜본다.
final mapWatchLikesProvider = Provider<WatchMyLikes>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 칸 뒤에 까는 지도 배경을 만든다. 앱은 네이버 지도를, 테스트는 단순한 배경을 연결한다.
final mapBackdropProvider = Provider<MapBackdropBuilder>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);
