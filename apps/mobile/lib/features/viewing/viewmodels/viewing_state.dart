import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/comment.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/domain/entities/neighbor.dart';
import 'package:monoon/domain/entities/story.dart';
import 'package:monoon/domain/usecases/open_cell.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';

/// 영상 화면이 보는 내 좋아요. 지도에도 같은 좋아요가 보인다.
final viewingLikesProvider = StreamProvider<MyLikes>(
  (ref) => ref.watch(viewingWatchLikesProvider)(),
);

/// 연 칸과 보여줄 사람들. 칸 화면을 닫으면 버리고, 다시 열면 그때의 본 기록과 좋아요로 다시 정한다.
final openedCellProvider = FutureProvider.autoDispose
    .family<OpenedCell?, String>(
      (ref, cellId) => ref.watch(openCellProvider)(cellId, now: DateTime.now()),
    );

/// 영상의 댓글. 먼저 단 것이 앞에 온다. 아무도 보지 않으면 버린다.
final commentsProvider = StreamProvider.autoDispose
    .family<List<Comment>, String>(
      (ref, videoId) => ref.watch(watchCommentsProvider)(videoId),
    );

/// 영상을 올린 사람과 나의 관계.
final neighborStatusProvider = StreamProvider.autoDispose
    .family<NeighborStatus, String>(
      (ref, authorId) => ref.watch(watchNeighborStatusProvider)(authorId),
    );

/// 이웃으로 처음 추가할 때의 안내를 이미 보여줬는지.
///
/// 지금은 앱을 실행하는 동안 한 번만 보여준다. 서버를 붙이면 계정마다 한 번으로 바꾼다.
final neighborNoticeShownProvider = NotifierProvider<NeighborNoticeShown, bool>(
  NeighborNoticeShown.new,
);

class NeighborNoticeShown extends Notifier<bool> {
  @override
  bool build() => false;

  void markShown() => state = true;
}

/// 한 사람의 영상 묶음. 화면을 닫으면 버리고, 다시 열면 그때의 영상으로 다시 묶는다.
final openedPersonProvider = FutureProvider.autoDispose
    .family<Story?, ({String authorId, String? videoId})>(
      (ref, key) =>
          ref.watch(openPersonProvider)(key.authorId, videoId: key.videoId),
    );
