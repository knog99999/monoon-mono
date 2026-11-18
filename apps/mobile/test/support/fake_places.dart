import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/repositories/place_repository.dart';

/// 정해 둔 가게와 명소를 돌려주거나, [fails]가 참이면 찾지 못하는 가짜 장소 저장소.
///
/// 몇 번 불렸는지 [calls]로 센다. 실패한 뒤 저절로 다시 부르지 않는지 볼 때 쓴다.
class FakePlaces implements PlaceRepository {
  FakePlaces(this.stores, {this.landmarks = const []});

  /// 돌려줄 가게. 가까운 순으로 넣는다.
  final List<PlaceTag> stores;

  /// 돌려줄 명소. 가까운 순으로 넣는다.
  final List<PlaceTag> landmarks;

  /// 참이면 [PlaceSearchException]을 던진다.
  bool fails = false;

  /// 불린 횟수.
  int calls = 0;

  @override
  Future<NearbyPlaces> nearby(String cellId) async {
    calls++;
    if (fails) throw const PlaceSearchException('가짜 실패');
    return (landmarks: landmarks, stores: stores);
  }
}
