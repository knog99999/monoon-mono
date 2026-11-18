import 'package:meta/meta.dart';
import 'package:monoon/domain/entities/video_post.dart';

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

  /// 처음 보여줄 영상의 위치.
  final int entryIndex;

  /// 처음 보여줄 영상. 그 칸에서 이 사람이 올린 영상 가운데 좋아요가 가장 많은 것이다.
  VideoPost get entry => videos[entryIndex];

  String get authorId => entry.authorId;
  String get author => entry.author;
}

/// 한 칸의 영상을 올린 사람별로 묶어 재생할 순서대로 돌려준다.
///
/// 순서의 규칙은 다음과 같다. 정본은 `docs/function-spec/viewing.md`의 재생 순서다.
///
/// 1. 이 칸에 아직 안 본 영상이 있는 사람이 먼저 나오고, 다 본 사람은 그 뒤에 나온다.
/// 2. 그 안에서는 가장 최근에 올린 사람과 가장 뜨거운 사람을 번갈아 놓는다.
/// 3. 한 사람은 한 번만 나온다.
///
/// 처음 보여줄 영상은 그 사람이 이 칸에 올린 영상 가운데 안 본 것 중에서
/// 좋아요가 가장 많은 영상이다. 다 봤으면 좋아요가 가장 많은 영상이다.
///
/// - [cellVideos]: 이 칸에 올라온 영상.
/// - [recentBy]: 어떤 사람이 최근 24시간에 올린 영상을 칸과 상관없이 모두 돌려준다.
/// - [likesOf]: 내가 누른 좋아요까지 반영한 좋아요 수.
/// - [now]: 뜨거운 정도를 계산할 기준 시각.
/// - [isSeen]: 내가 이미 본 영상인지. 주지 않으면 모두 안 본 것으로 친다.
List<Story> storiesOfCell({
  required Iterable<VideoPost> cellVideos,
  required Iterable<VideoPost> Function(String authorId) recentBy,
  required int Function(VideoPost) likesOf,
  required DateTime now,
  bool Function(VideoPost)? isSeen,
}) {
  bool seen(VideoPost video) => isSeen?.call(video) ?? false;

  final byAuthor = <String, List<VideoPost>>{};
  for (final video in cellVideos) {
    byAuthor.putIfAbsent(video.authorId, () => []).add(video);
  }

  final latestInCell = <Story, DateTime>{};
  final unseen = <Story>[];
  final allSeen = <Story>[];
  for (final MapEntry(key: authorId, value: inCell) in byAuthor.entries) {
    final notSeen = inCell.where((video) => !seen(video)).toList();
    final entry = sortVideos(
      notSeen.isEmpty ? inCell : notSeen,
      VideoSort.popular,
      likesOf: likesOf,
    ).first;

    // 이 칸의 영상이 빠지지 않도록 합친 뒤 올린 순서로 놓는다.
    final all = <String, VideoPost>{
      for (final video in recentBy(authorId)) video.id: video,
      for (final video in inCell) video.id: video,
    }.values.toList()..sort((a, b) => a.postedAt.compareTo(b.postedAt));

    final story = Story(videos: all, entryIndex: all.indexOf(entry));
    (notSeen.isEmpty ? allSeen : unseen).add(story);
    latestInCell[story] = inCell
        .map((video) => video.postedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
  }

  int byNewest(Story a, Story b) =>
      latestInCell[b]!.compareTo(latestInCell[a]!);

  double heat(Story story) =>
      hotScore(story.entry, likes: likesOf(story.entry), now: now);

  /// 가장 최근에 올린 사람과 가장 뜨거운 사람을 번갈아 놓는다.
  List<Story> alternate(List<Story> stories) {
    final newestFirst = [...stories]..sort(byNewest);
    final hottestFirst = [...stories]
      ..sort((a, b) {
        final byHeat = heat(b).compareTo(heat(a));
        return byHeat != 0 ? byHeat : byNewest(a, b);
      });

    final ordered = <Story>{};
    for (var i = 0; i < stories.length; i++) {
      ordered
        ..add(newestFirst[i])
        ..add(hottestFirst[i]);
    }
    return ordered.toList();
  }

  return [...alternate(unseen), ...alternate(allSeen)];
}
