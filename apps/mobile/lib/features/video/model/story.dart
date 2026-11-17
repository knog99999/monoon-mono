import 'package:flutter/foundation.dart';

import 'video_post.dart';

/// 한 사람이 최근 24시간 동안 올린 영상 묶음.
///
/// 영상 화면에서 좌우로 넘겨 보는 단위다. 다른 칸에서 올린 영상도 들어 있다.
/// 규칙의 정본은 `docs/function-spec/viewing.md`다.
@immutable
class Story {
  const Story({required this.videos, required this.entryIndex})
    : assert(entryIndex >= 0 && entryIndex < videos.length);

  /// 올린 순서대로다. 먼저 올린 영상이 앞에 온다.
  final List<VideoPost> videos;

  /// 처음 보여줄 영상의 위치. 칸 페이지에서 대표로 보여준 영상이다.
  final int entryIndex;

  /// 대표 영상. 그 칸에서 이 사람이 올린 영상 가운데 좋아요가 가장 많은 것이다.
  VideoPost get entry => videos[entryIndex];

  String get authorId => entry.authorId;
  String get author => entry.author;
}

/// 한 칸의 영상을 올린 사람별로 묶어 재생할 순서대로 돌려준다.
///
/// 순서는 지도에서 글이 떠오르는 순서와 같다. 가장 최근에 올린 사람,
/// 좋아요가 가장 많은 사람, 그다음으로 최근에 올린 사람 순으로 번갈아 나온다.
/// 한 사람은 한 번만 나온다.
///
/// - [cellVideos]: 이 칸에 올라온 영상.
/// - [recentBy]: 어떤 사람이 최근 24시간에 올린 영상을 칸과 상관없이 모두 돌려준다.
/// - [likesOf]: 내가 누른 좋아요까지 반영한 좋아요 수.
List<Story> storiesOfCell({
  required Iterable<VideoPost> cellVideos,
  required Iterable<VideoPost> Function(String authorId) recentBy,
  required int Function(VideoPost) likesOf,
}) {
  final byAuthor = <String, List<VideoPost>>{};
  for (final video in cellVideos) {
    byAuthor.putIfAbsent(video.authorId, () => []).add(video);
  }

  final latestInCell = <Story, DateTime>{};
  final stories = <Story>[];
  for (final MapEntry(key: authorId, value: inCell) in byAuthor.entries) {
    final entry = sortVideos(inCell, VideoSort.popular, likesOf: likesOf).first;

    // 이 칸의 영상이 빠지지 않도록 합친 뒤 올린 순서로 놓는다.
    final all = <String, VideoPost>{
      for (final video in recentBy(authorId)) video.id: video,
      for (final video in inCell) video.id: video,
    }.values.toList()..sort((a, b) => a.postedAt.compareTo(b.postedAt));

    final story = Story(videos: all, entryIndex: all.indexOf(entry));
    stories.add(story);
    latestInCell[story] = inCell
        .map((video) => video.postedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
  }

  int byNewest(Story a, Story b) =>
      latestInCell[b]!.compareTo(latestInCell[a]!);

  final newestFirst = [...stories]..sort(byNewest);
  final popularFirst = [...stories]
    ..sort((a, b) {
      final byLikes = likesOf(b.entry).compareTo(likesOf(a.entry));
      return byLikes != 0 ? byLikes : byNewest(a, b);
    });

  // 최근에 올린 사람과 좋아요가 많은 사람을 번갈아 놓는다.
  final ordered = <Story>{};
  for (var i = 0; i < stories.length; i++) {
    ordered
      ..add(newestFirst[i])
      ..add(popularFirst[i]);
  }
  return ordered.toList();
}
