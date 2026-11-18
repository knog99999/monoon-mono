import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/usecases/comments.dart';
import 'package:monoon/domain/usecases/likes.dart';
import 'package:monoon/domain/usecases/neighbors.dart';
import 'package:monoon/domain/usecases/open_cell.dart';
import 'package:monoon/domain/usecases/seen.dart';
import 'package:monoon/features/viewing/playback/video_playback.dart';

// 영상 보기에 필요한 장치와 유스케이스. 실제 구현은 `app/di`가, 테스트에서는 가짜가 연결한다.

/// 영상 화면이 영상을 재생할 장치를 만든다.
final videoPlaybackFactoryProvider = Provider<VideoPlaybackFactory>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 좋아요 버튼에 보여줄 내 좋아요를 지켜본다.
final viewingWatchLikesProvider = Provider<WatchMyLikes>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 영상의 좋아요를 누르거나 취소한다.
final toggleLikeProvider = Provider<ToggleLike>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 재생이 시작된 영상을 본 것으로 기록한다.
final markSeenProvider = Provider<MarkSeen>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 칸을 열 때 보여줄 사람들과 그 순서를 정한다.
final openCellProvider = Provider<OpenCell>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 영상의 댓글을 지켜본다.
final watchCommentsProvider = Provider<WatchComments>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 영상에 내 댓글을 단다.
final addCommentProvider = Provider<AddComment>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 내 댓글을 지운다.
final deleteCommentProvider = Provider<DeleteComment>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 댓글의 좋아요를 누르거나 취소한다.
final toggleCommentLikeProvider = Provider<ToggleCommentLike>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 영상을 올린 사람과 나의 관계를 지켜본다.
final watchNeighborStatusProvider = Provider<WatchNeighborStatus>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 영상을 올린 사람을 이웃으로 추가한다.
final addNeighborProvider = Provider<AddNeighbor>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 이웃에서 뺀다.
final removeNeighborProvider = Provider<RemoveNeighbor>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

/// 한 사람의 최근 24시간 영상을 이어서 볼 수 있게 묶는다.
final openPersonProvider = Provider<OpenPerson>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);
