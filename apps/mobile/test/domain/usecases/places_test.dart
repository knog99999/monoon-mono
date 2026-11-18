import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_place_repository.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/usecases/places.dart';

void main() {
  const places = [
    PlaceTag(id: 'a', name: '모퉁이 카페', cellId: 'c'),
    PlaceTag(id: 'b', name: 'Cafe Lily', cellId: 'c'),
    PlaceTag(id: 'c', name: '골목 빵집', cellId: 'c'),
  ];

  test('이름에 찾는 말이 들어 있는 장소만 남기고, 띄어쓰기와 대소문자는 가리지 않는다', () {
    expect(filterPlaces(places, '모퉁이카페').map((p) => p.id), ['a']);
    expect(filterPlaces(places, 'CAFE').map((p) => p.id), ['b']);
    expect(filterPlaces(places, ' 빵 ').map((p) => p.id), ['c']);
  });

  test('찾는 말이 비어 있으면 모두 남긴다', () {
    expect(filterPlaces(places, '  '), places);
  });

  test('직접 쓴 장소는 앞뒤 빈칸을 빼고, 업종 없이 그 칸에 있는 것으로 친다', () {
    final place = PlaceTag.custom(name: '  반포 한강공원 ', cellId: 'my-cell');

    expect(place.isCustom, isTrue);
    expect(place.name, '반포 한강공원');
    expect(place.category, isNull);
    expect(place.cellId, 'my-cell');
  });

  test('예시 명소와 가게는 물어본 칸에 있는 것으로 친다', () async {
    final found = await FindNearbyPlaces(const SamplePlaceRepository())(
      'my-cell',
    );

    expect(found.landmarks, isNotEmpty);
    expect(found.stores, isNotEmpty);
    for (final place in [...found.landmarks, ...found.stores]) {
      expect(place.cellId, 'my-cell');
      expect(place.isCustom, isFalse);
    }
  });
}
