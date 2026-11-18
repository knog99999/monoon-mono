import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/neighbor.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/features/social/providers/social_providers.dart';

/// 내가 추가한 이웃. 영상 화면에서 추가하거나 빼면 바로 바뀐다.
final neighborsProvider = StreamProvider<List<Neighbor>>(
  (ref) => ref.watch(socialWatchNeighborsProvider)(),
);

/// 이웃이 최근 24시간 안에 올린 영상. 최신순이다.
final neighborFeedProvider = StreamProvider<List<VideoPost>>(
  (ref) => ref.watch(watchNeighborFeedProvider)(),
);
