import 'package:flutter/widgets.dart';
import 'package:monoon/domain/entities/video_post.dart';

/// 내가 본 영상을 기억한다.
///
/// 재생 순서를 정할 때 아직 안 본 영상이 있는 사람을 먼저 보여주려고 쓴다.
/// 서버를 붙이기 전이라 앱을 실행하는 동안에만 유지된다.
/// 규칙의 정본은 `docs/function-spec/viewing.md`의 재생 순서다.
class SeenVideos {
  final Set<String> _ids = {};

  bool contains(VideoPost video) => _ids.contains(video.id);

  /// 영상을 본 것으로 기록한다.
  void add(VideoPost video) => _ids.add(video.id);
}

/// [SeenVideos]를 아래 위젯들에게 전달한다.
///
/// 본 영상이 늘어도 화면을 다시 그리지 않는다. 순서는 칸을 열 때 한 번 정하기 때문이다.
class SeenScope extends InheritedWidget {
  const SeenScope({super.key, required this.seen, required super.child});

  final SeenVideos seen;

  static SeenVideos of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<SeenScope>();
    assert(scope != null, 'SeenScope가 위젯 트리 위쪽에 없습니다.');
    return scope!.seen;
  }

  @override
  bool updateShouldNotify(SeenScope oldWidget) => seen != oldWidget.seen;
}
