import 'package:meta/meta.dart';

/// 영상에 붙이는 가게나 장소.
///
/// 장소의 정확한 좌표는 담지 않고, 장소가 있는 칸만 담는다.
/// 규칙의 정본은 `docs/function-spec/posting.md`의 "장소 태그"다.
@immutable
class PlaceTag {
  const PlaceTag({
    required this.id,
    required this.name,
    required this.cellId,
    this.category,
  });

  /// 사용자가 이름을 직접 쓴 장소. 목록에 없는 공원이나 역에 쓴다.
  ///
  /// 직접 쓴 장소는 내 칸에 있는 것으로 친다.
  factory PlaceTag.custom({required String name, required String cellId}) =>
      PlaceTag(id: customId, name: name.trim(), cellId: cellId);

  /// 직접 쓴 장소의 구분값.
  static const customId = 'custom';

  /// 장소를 구분하는 값. 직접 쓴 장소는 [customId]다.
  final String id;

  /// 장소 이름.
  final String name;

  /// 업종. 직접 쓴 장소는 없다.
  final String? category;

  /// 장소가 있는 칸.
  final String cellId;

  /// 사용자가 이름을 직접 쓴 장소인지.
  bool get isCustom => id == customId;

  @override
  bool operator ==(Object other) =>
      other is PlaceTag &&
      other.id == id &&
      other.name == name &&
      other.category == category &&
      other.cellId == cellId;

  @override
  int get hashCode => Object.hash(id, name, category, cellId);

  @override
  String toString() => 'PlaceTag($id, $name, $category, $cellId)';
}

/// 칸 둘레에서 영상에 붙일 수 있는 장소. 둘 다 칸 가운데에서 가까운 것이 앞에 온다.
///
/// - [landmarks]: 공원, 관광지, 문화시설 같은 명소.
/// - [stores]: 가게.
typedef NearbyPlaces = ({List<PlaceTag> landmarks, List<PlaceTag> stores});
