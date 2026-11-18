import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/repositories/place_repository.dart';

/// 정해 둔 장소를 돌려주거나, [fails]가 참이면 찾지 못하는 가짜 장소 저장소.
///
/// 몇 번 불렸는지 [calls]로 센다. 실패한 뒤 저절로 다시 부르지 않는지 볼 때 쓴다.
class FakePlaces implements PlaceRepository {
  FakePlaces(this.places);

  /// 돌려줄 장소. 가까운 순으로 넣는다.
  final List<PlaceTag> places;

  /// 참이면 [PlaceSearchException]을 던진다.
  bool fails = false;

  /// 불린 횟수.
  int calls = 0;

  @override
  Future<List<PlaceTag>> nearby(String cellId) async {
    calls++;
    if (fails) throw const PlaceSearchException('가짜 실패');
    return places;
  }
}
