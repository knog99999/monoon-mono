import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/features/viewing/screens/video_viewer_page.dart';
import 'package:monoon/features/viewing/viewmodels/viewing_state.dart';

/// 한 사람의 최근 24시간 영상 화면. 경로로 사람의 구분값만 받는다.
///
/// 이웃 탭에서 영상을 누르면 열린다. 칸과 상관없이 모은 화면이라 위치는 동 이름까지만 보여준다.
class PersonScreen extends ConsumerWidget {
  const PersonScreen({super.key, required this.authorId, this.videoId});

  final String authorId;

  /// 처음 보여줄 영상. 없으면 가장 최근 영상이다.
  final String? videoId;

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
    return VideoViewerPage(
      // 어느 칸에서 올렸는지는 동 이름까지만 보여준다.
      cellId: '',
      cellName: name,
      videoCount: story?.videos.length ?? 0,
      stories: [?story],
      title: '$name님의 영상',
      subtitle: '최근 24시간 · 영상 ${story?.videos.length ?? 0}개',
    );
  }
}
