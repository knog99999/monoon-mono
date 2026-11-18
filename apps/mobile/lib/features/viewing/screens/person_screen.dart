import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/neighbor.dart';
import 'package:monoon/features/viewing/screens/video_viewer_page.dart';
import 'package:monoon/features/viewing/viewmodels/viewing_state.dart';

/// 한 사람의 최근 24시간 영상 화면. 경로로 사람의 구분값만 받는다.
///
/// 이웃 탭이나 알림에서 열린다. 칸과 상관없이 모은 화면이라 위치는 동 이름까지만 보여준다.
class PersonScreen extends ConsumerWidget {
  const PersonScreen({
    super.key,
    required this.authorId,
    this.videoId,
    this.showComments = false,
  });

  final String authorId;

  /// 처음 보여줄 영상. 없으면 가장 최근 영상이다.
  final String? videoId;

  /// 참이면 처음 보여주는 영상의 댓글 창을 열어 둔다. 댓글 알림에서 들어올 때 쓴다.
  final bool showComments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opened = ref.watch(
      openedPersonProvider((authorId: authorId, videoId: videoId)),
    );
    if (opened.isLoading && !opened.hasValue) {
      return const Scaffold(backgroundColor: Colors.black);
    }

    final story = opened.value;
    final name = story?.entry.author ?? '';
    final mine =
        ref.watch(neighborStatusProvider(authorId)).value == NeighborStatus.me;
    return VideoViewerPage(
      // 어느 칸에서 올렸는지는 동 이름까지만 보여준다.
      cellId: '',
      cellName: name,
      videoCount: story?.videos.length ?? 0,
      stories: [?story],
      title: mine ? '내 영상' : '$name님의 영상',
      subtitle: '최근 24시간 · 영상 ${story?.videos.length ?? 0}개',
      showCommentsOnOpen: showComments,
    );
  }
}
