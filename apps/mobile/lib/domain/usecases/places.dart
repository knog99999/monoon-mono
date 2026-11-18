import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/repositories/place_repository.dart';

/// 칸 둘레에서 영상에 붙일 명소와 가게를 찾는다. 칸 가운데에서 가까운 것이 앞에 온다.
class FindNearbyPlaces {
  const FindNearbyPlaces(this._places);

  final PlaceRepository _places;

  Future<NearbyPlaces> call(String cellId) => _places.nearby(cellId);
}

/// [places] 가운데 이름에 [query]가 들어 있는 장소. 띄어쓰기와 대소문자는 가리지 않는다.
///
/// 상가정보에는 이름으로 찾는 기능이 없어서, 받아 온 장소를 앱에서 거른다.
List<PlaceTag> filterPlaces(List<PlaceTag> places, String query) {
  String normalize(String text) =>
      text.replaceAll(RegExp(r'\s+'), '').toLowerCase();
  final needle = normalize(query);
  if (needle.isEmpty) return places;
  return [
    for (final place in places)
      if (normalize(place.name).contains(needle)) place,
  ];
}
