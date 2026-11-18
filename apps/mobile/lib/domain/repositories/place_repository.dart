import 'package:monoon/domain/entities/place_tag.dart';

/// 영상에 붙일 장소를 찾지 못했다.
class PlaceSearchException implements Exception {
  const PlaceSearchException([this.message]);

  final String? message;

  @override
  String toString() => 'PlaceSearchException($message)';
}

/// 영상에 붙일 장소를 찾는다.
abstract class PlaceRepository {
  /// 칸 [cellId] 둘레의 명소와 가게.
  ///
  /// 내 정확한 좌표가 아니라 칸의 가운데를 기준으로 찾는다.
  /// 가게를 찾지 못하면 [PlaceSearchException]을 던진다. 명소만 찾지 못하면 명소 없이 돌려준다.
  Future<NearbyPlaces> nearby(String cellId);
}
