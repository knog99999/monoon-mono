import 'package:meta/meta.dart';
import 'package:monoon/domain/entities/place_tag.dart';

/// 영상의 가장 긴 길이. 규칙의 정본은 `docs/function-spec/posting.md`다.
const Duration maxVideoLength = Duration(seconds: 5);

/// 영상의 가장 짧은 길이.
const Duration minVideoLength = Duration(seconds: 1);

/// 게시물 하나. 최대 5초의 영상과 설명으로 이루어진다.
///
/// 규칙의 정본은 `docs/function-spec/posting.md`다.
@immutable
class VideoPost {
  const VideoPost({
    required this.id,
    required this.authorId,
    required this.author,
    required this.caption,
    required this.postedAt,
    required this.likes,
    required this.cellId,
    required this.areaName,
    this.length = const Duration(seconds: 5),
    this.filePath,
    this.videoUrl,
    this.place,
  });

  final String id;

  /// 올린 사람을 구분하는 값. 닉네임은 바뀔 수 있어서 따로 둔다.
  final String authorId;

  /// 올린 사람의 닉네임.
  final String author;

  /// 설명. 선택 사항이라 비어 있을 수 있다.
  final String caption;

  final DateTime postedAt;

  /// 서버가 알려준 좋아요 수. 내가 방금 누른 좋아요는 들어 있지 않다.
  final int likes;

  /// 영상을 찍은 칸.
  final String cellId;

  /// 영상을 찍은 곳의 동 이름. 칸보다 넓은 범위로 위치를 보여줄 때 쓴다.
  final String areaName;

  /// 영상 길이. 최대 5초다.
  final Duration length;

  /// 기기에 저장된 영상 파일의 경로. 내가 이 기기에서 방금 찍어 올린 영상에만 있다.
  final String? filePath;

  /// 영상을 받을 주소. 다른 사람이 올린 영상에 있다.
  ///
  /// 서버의 영상은 `http`/`https` 주소다. 예시 영상은 앱에 넣은 파일을
  /// `asset:assets/sample_videos/<파일>` 꼴로 가리킨다.
  final String? videoUrl;

  /// 재생할 영상이 있는 곳. 기기의 파일이 있으면 그것을, 없으면 [videoUrl]을 쓴다.
  ///
  /// 둘 다 없으면 null이고, 영상 화면은 색 배경만 보여준다.
  String? get source => filePath ?? videoUrl;

  /// 올린 사람이 붙인 장소. 선택 사항이라 없을 수 있다.
  final PlaceTag? place;
}

/// 영상을 줄 세우는 기준.
enum VideoSort {
  /// 좋아요가 많은 순서. 좋아요 수가 같으면 최신 영상이 먼저다.
  popular,

  /// 최근에 올린 순서.
  newest,
}

/// 영상을 정렬한다.
///
/// [likesOf]는 내가 누른 좋아요까지 반영한 좋아요 수를 돌려준다.
List<VideoPost> sortVideos(
  Iterable<VideoPost> videos,
  VideoSort sort, {
  required int Function(VideoPost) likesOf,
}) {
  int byNewest(VideoPost a, VideoPost b) => b.postedAt.compareTo(a.postedAt);

  final sorted = [...videos];
  switch (sort) {
    case VideoSort.popular:
      sorted.sort((a, b) {
        final byLikes = likesOf(b).compareTo(likesOf(a));
        return byLikes != 0 ? byLikes : byNewest(a, b);
      });
    case VideoSort.newest:
      sorted.sort(byNewest);
  }
  return sorted;
}

/// 영상의 뜨거운 정도. 좋아요 수를 올린 지 지난 시간으로 나눈 값이다.
///
/// 같은 좋아요라도 오래된 영상일수록 낮다. 식의 정본은 `docs/function-spec/viewing.md`의 재생 순서다.
///
/// - 좋아요에 1을 더해서, 좋아요가 없는 새 영상도 시간에 따라 순서가 정해지게 한다.
/// - 지난 시간에 2를 더해서, 방금 올라온 영상의 값이 지나치게 커지지 않게 한다.
double hotScore(VideoPost video, {required int likes, required DateTime now}) {
  final age = now.difference(video.postedAt);
  // 시계가 어긋나 올린 시각이 지금보다 뒤여도 값이 튀지 않게 0 아래로는 내리지 않는다.
  final hours = age.isNegative ? 0.0 : age.inSeconds / 3600;
  return (likes + 1) / (hours + 2);
}
