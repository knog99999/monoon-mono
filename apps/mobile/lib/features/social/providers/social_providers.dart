import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/usecases/neighbors.dart';

// 이웃 탭에 필요한 유스케이스. 실제 구현은 `app/di`가, 테스트에서는 가짜 저장소가 연결한다.

/// 내 이웃을 지켜본다.
final socialWatchNeighborsProvider = Provider<WatchNeighbors>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 이웃이 최근 24시간 안에 올린 영상을 최신순으로 지켜본다.
final watchNeighborFeedProvider = Provider<WatchNeighborFeed>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);
