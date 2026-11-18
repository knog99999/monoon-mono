import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/features/posting/providers/posting_providers.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/posting/screens/compose_page.dart';
import 'package:monoon/features/posting/screens/record_page.dart';

/// 영상을 찍고, 설명을 쓰고, 찍은 칸에 올린다. 올렸으면 올린 곳을, 그만두면 null을 돌려준다.
///
/// - 찍기 전에 내 칸이 바뀌면 올라갈 칸 이름도 따라 바뀐다.
/// - 찍은 순간의 칸에 올라간다. 설명을 쓰는 동안 다른 칸으로 옮겨도 바뀌지 않는다.
/// - 설명을 쓰는 화면에서 뒤로 가면 다시 찍는다. 찍는 화면을 닫으면 그만둔다.
///
/// 규칙의 정본은 `docs/function-spec/posting.md`다.
/// 이 흐름 안에서 오가는 화면은 이 기능이 정하므로 경로 표에 넣지 않는다.
Future<MyPlace?> recordAndPost(
  BuildContext context,
  WidgetRef ref, {
  required ValueListenable<MyPlace?> here,
}) async {
  final navigator = Navigator.of(context);
  final post = ref.read(postVideoProvider);

  while (true) {
    final video = await navigator.push<RecordedVideo>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ValueListenableBuilder<MyPlace?>(
          valueListenable: here,
          builder: (context, place, _) =>
              RecordPage(cellName: place?.cellName ?? ''),
        ),
      ),
    );
    if (video == null) return null;

    final place = here.value;
    if (place == null) return null;

    final composed = await navigator.push<Composed>(
      MaterialPageRoute(
        builder: (_) => ComposePage(
          video: video,
          cellId: place.cellId,
          cellName: place.cellName,
        ),
      ),
    );
    if (composed == null) continue;

    await post(
      place: place,
      filePath: video.path,
      length: video.length,
      caption: composed.caption,
      tag: composed.place,
    );
    return place;
  }
}
