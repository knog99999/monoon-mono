import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/usecases/likes.dart';
import 'package:monoon/domain/usecases/neighborhood.dart';
import 'package:monoon/domain/usecases/open_cell.dart';

// 지도에 필요한 유스케이스. 실제 구현은 `app/di`가, 테스트에서는 가짜 저장소가 연결한다.

/// 내가 있는 곳을 가운데 둔 동네를 지켜본다.
final mapWatchNeighborhoodProvider = Provider<WatchNeighborhood>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 칸의 테두리와 떠오르는 글에 반영할 내 좋아요를 지켜본다.
final mapWatchLikesProvider = Provider<WatchMyLikes>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 칸을 열 때 보여줄 사람들과 그 순서를 정한다.
final openCellProvider = Provider<OpenCell>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);
