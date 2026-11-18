import 'package:flutter/widgets.dart';
import 'package:monoon/domain/entities/video_post.dart';

/// 내가 누른 좋아요를 기억한다.
///
/// 서버를 붙이기 전이라 앱을 실행하는 동안에만 유지된다.
/// 좋아요를 누르면 지도의 칸 테두리, 영상 화면의 숫자, 재생 순서가 함께 바뀐다.
class LikeController extends ChangeNotifier {
  final Set<String> _liked = {};

  bool isLiked(VideoPost video) => _liked.contains(video.id);

  /// 내가 누른 좋아요까지 반영한 좋아요 수.
  int likesOf(VideoPost video) => video.likes + (isLiked(video) ? 1 : 0);

  /// 좋아요를 누르거나 취소한다.
  void toggle(VideoPost video) {
    if (!_liked.remove(video.id)) _liked.add(video.id);
    notifyListeners();
  }
}

/// [LikeController]를 아래 위젯들에게 전달한다. 좋아요가 바뀌면 이를 읽은 위젯이 다시 그려진다.
class LikeScope extends InheritedNotifier<LikeController> {
  const LikeScope({
    super.key,
    required LikeController controller,
    required super.child,
  }) : super(notifier: controller);

  static LikeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LikeScope>();
    assert(scope != null, 'LikeScope가 위젯 트리 위쪽에 없습니다.');
    return scope!.notifier!;
  }
}
