import 'dart:async';

import 'package:monoon/core/utils/watch_stream.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/domain/repositories/like_repository.dart';

/// 내가 누른 좋아요를 앱을 실행하는 동안만 기억한다. 서버를 붙이기 전까지 쓴다.
class SampleLikeRepository implements LikeRepository {
  MyLikes _likes = const MyLikes();
  final _changes = StreamController<void>.broadcast(sync: true);

  /// 지금 누른 좋아요.
  MyLikes get current => _likes;

  @override
  Stream<MyLikes> watch() => watchWithCurrent(() => _likes, _changes.stream);

  @override
  Future<void> toggle(String videoId) async {
    _likes = _likes.toggled(videoId);
    _changes.add(null);
  }
}
