import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/comment.dart';
import 'package:monoon/domain/entities/my_likes.dart';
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
