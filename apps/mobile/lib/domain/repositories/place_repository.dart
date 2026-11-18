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
  /// 칸 [cellId]의 가운데에서 가까운 장소. 가까운 것이 앞에 온다.
  ///
  /// 내 정확한 좌표가 아니라 칸의 가운데를 기준으로 찾는다.
  /// 찾지 못하면 [PlaceSearchException]을 던진다.
  Future<List<PlaceTag>> nearby(String cellId);
}
