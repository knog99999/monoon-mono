import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/features/map/providers/map_providers.dart';

/// [MyPlace]를 가운데 둔 동네. 내가 영상을 올리면 새 동네로 바뀐다.
final neighborhoodProvider = StreamProvider.family<Neighborhood, MyPlace>(
  (ref, place) => ref.watch(mapWatchNeighborhoodProvider)(place),
);

/// 지도가 보는 내 좋아요. 영상 화면에서 누른 좋아요도 바로 반영된다.
final mapLikesProvider = StreamProvider<MyLikes>(
  (ref) => ref.watch(mapWatchLikesProvider)(),
);

/// 지금 보여줄 내 좋아요. 처음 값이 오기 전에는 아무것도 누르지 않은 것으로 본다.
MyLikes watchMapLikes(WidgetRef ref) =>
    ref.watch(mapLikesProvider).value ?? const MyLikes();
