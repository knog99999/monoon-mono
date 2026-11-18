import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';

/// 영상 화면이 보는 내 좋아요. 지도에도 같은 좋아요가 보인다.
final viewingLikesProvider = StreamProvider<MyLikes>(
  (ref) => ref.watch(viewingWatchLikesProvider)(),
);
