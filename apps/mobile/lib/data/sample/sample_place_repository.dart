import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/repositories/place_repository.dart';

/// 예시 가게. 이름, 업종.
const _samples = [
  ('모퉁이 카페', '카페'),
  ('골목 빵집', '빵/도넛'),
  ('동네 꽃집', '꽃집'),
  ('작은 서점', '서점'),
  ('한강 편의점', '편의점'),
  ('수제버거 성수점', '버거'),
  ('빈티지 옷가게', '중고 의류 소매업'),
];

/// 어느 칸에서나 같은 예시 가게를 돌려준다. 공공데이터포털 인증키가 없을 때 쓴다.
///
/// 예시 가게는 모두 물어본 칸에 있는 것으로 친다.
class SamplePlaceRepository implements PlaceRepository {
  const SamplePlaceRepository();

  @override
  Future<List<PlaceTag>> nearby(String cellId) async => [
    for (final (index, (name, category)) in _samples.indexed)
      PlaceTag(
        id: 'sample-place-$index',
        name: name,
        category: category,
        cellId: cellId,
      ),
  ];
}
