import 'package:monoon/domain/entities/my_likes.dart';

/// 내가 누른 좋아요를 들고 있다.
///
/// 지도와 영상 화면이 같은 좋아요를 보므로, 한쪽에서 누르면 다른 쪽에도 바로 보인다.
abstract class LikeRepository {
  /// 내가 누른 좋아요. 지켜보기 시작하면 지금 값을 먼저 내고, 바뀔 때마다 새 값을 낸다.
  Stream<MyLikes> watch();

  /// [videoId]의 좋아요를 누르거나 취소한다.
  Future<void> toggle(String videoId);
}
