import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/features/viewing/screens/video_viewer_page.dart';
import 'package:monoon/features/viewing/viewmodels/viewing_state.dart';

/// 칸의 영상 화면. 경로로 칸의 구분값만 받아, 보여줄 사람들과 순서를 스스로 정한다.
///
/// 정하는 동안에는 검은 화면을 보여준다. 모르는 칸이면 영상이 없는 칸으로 보여준다.
class CellScreen extends ConsumerWidget {
  const CellScreen({super.key, required this.cellId});

  final String cellId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opened = ref.watch(openedCellProvider(cellId));
    if (opened.isLoading && !opened.hasValue) {
      return const Scaffold(backgroundColor: Colors.black);
    }

    final cell = opened.value?.cell;
    return VideoViewerPage(
      cellId: cellId,
      cellName: cell?.name ?? '',
      videoCount: cell?.videoCount ?? 0,
      stories: opened.value?.stories ?? const [],
    );
  }
}
