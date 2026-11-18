import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:monoon/data/device/device_place_locator.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/repositories/place_repository.dart';

/// 칸의 가운데 좌표를 돌려준다.
typedef CellCenterOf =
    Future<({double latitude, double longitude})> Function(String cellId);

/// 공공데이터포털의 소상공인시장진흥공단 상가(상권)정보로 칸 둘레의 가게를 찾는다.
///
/// - 내 정확한 좌표 대신 칸의 가운데를 기준으로 반경 안의 가게를 받아 온다.
/// - 사람이 찾아가는 업종([categories])만 받는다. 사무실이나 부동산은 붙일 일이 없다.
/// - 상가정보는 가까운 순으로 주지 않아서, 업종마다 반경 안의 가게를 모두 받아 앱에서 줄 세운다.
/// - 상가정보는 이용허락범위에 제한이 없어, 가게 이름과 칸을 영상과 함께 저장해도 된다.
/// - 인증키는 공공데이터포털에서 받은 "일반 인증키(Decoding)"를 그대로 넘긴다.
///
/// 규칙의 정본은 `docs/function-spec/posting.md`의 "장소 태그"다.
class PublicDataPlaceRepository implements PlaceRepository {
  PublicDataPlaceRepository({
    required this._serviceKey,
    http.Client? client,
    CellCenterOf? centerOf,
    CellOf? cellOf,
    this.radiusMeters = 500,
    this.maxRows = 1000,
    this.categories = defaultCategories,
  }) : _client = client ?? http.Client(),
       _centerOf = centerOf ?? h3CenterOf,
       _cellOf = cellOf ?? h3CellOf;

  /// 반경 안의 상가업소를 돌려주는 주소.
  static final endpoint = Uri.parse(
    'https://apis.data.go.kr/B553077/api/open/sdsc2/storeListInRadius',
  );

  final String _serviceKey;
  final http.Client _client;
  final CellCenterOf _centerOf;
  final CellOf _cellOf;

  /// 칸 가운데에서 찾을 반경. 칸 한 변이 약 460m라 칸 전체가 들어간다.
  final int radiusMeters;

  /// 업종 하나에서 받아 올 가장 많은 가게 수. 성수동 반경 500m의 음식점이 600개쯤이다.
  final int maxRows;

  /// 받아 올 업종 대분류 코드.
  final List<String> categories;

  /// 사람이 찾아가 영상에 붙일 만한 업종 대분류. 음식, 소매, 예술·스포츠, 숙박.
  static const defaultCategories = ['I2', 'G2', 'R1', 'I1'];

  @override
  Future<List<PlaceTag>> nearby(String cellId) async {
    final ({double latitude, double longitude}) center;
    try {
      center = await _centerOf(cellId);
    } on FormatException {
      throw const PlaceSearchException('칸 번호로 위치를 알 수 없다');
    }

    final stores = [
      for (final found in await Future.wait([
        for (final category in categories) _storesIn(center, category),
      ]))
        ...found,
    ];

    final places = <({PlaceTag place, double distance})>[];
    final seen = <String>{};
    for (final store in stores) {
      final latitude = _number(store['lat']);
      final longitude = _number(store['lon']);
      final name = store['bizesNm'];
      if (latitude == null || longitude == null || name is! String) continue;
      if (name.trim().isEmpty) continue;
      final id = 'semas-${store['bizesId']}';
      if (!seen.add(id)) continue;

      final branch = store['brchNm'];
      final category = store['indsSclsNm'];
      places.add((
        place: PlaceTag(
          id: id,
          name: branch is String && branch.trim().isNotEmpty
              ? '${name.trim()} ${branch.trim()}'
              : name.trim(),
          category: category is String && category.trim().isNotEmpty
              ? category.trim()
              : null,
          cellId: await _cellOf(latitude, longitude),
        ),
        distance: _distance(
          center.latitude,
          center.longitude,
          latitude,
          longitude,
        ),
      ));
    }

    places.sort((a, b) => a.distance.compareTo(b.distance));
    return [for (final entry in places) entry.place];
  }

  /// [center]에서 반경 안에 있는 업종 [category]의 가게.
  Future<List<Map<String, Object?>>> _storesIn(
    ({double latitude, double longitude}) center,
    String category,
  ) async {
    final uri = endpoint.replace(
      queryParameters: {
        'serviceKey': _serviceKey,
        'pageNo': '1',
        'numOfRows': '$maxRows',
        'radius': '$radiusMeters',
        'cx': '${center.longitude}',
        'cy': '${center.latitude}',
        'indsLclsCd': category,
        'type': 'json',
      },
    );

    final http.Response response;
    try {
      response = await _client.get(uri);
    } on Exception catch (error) {
      throw PlaceSearchException('연결하지 못했다: $error');
    }
    if (response.statusCode != 200) {
      throw PlaceSearchException('응답 코드 ${response.statusCode}');
    }

    final Object? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // 인증키가 틀리면 JSON이 아니라 XML 오류가 온다.
      throw const PlaceSearchException('알아볼 수 없는 응답');
    }
    return _storesFrom(json);
  }

  /// 응답에서 가게 목록을 꺼낸다. 둘레에 가게가 없으면 빈 목록이다.
  List<Map<String, Object?>> _storesFrom(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const PlaceSearchException('알아볼 수 없는 응답');
    }
    final header = json['header'];
    final code = header is Map<String, Object?> ? header['resultCode'] : null;
    // 03: 찾은 결과가 없다.
    if (code == '03') return const [];
    if (code != '00') {
      final message = header is Map<String, Object?>
          ? header['resultMsg']
          : null;
      throw PlaceSearchException('결과 코드 $code: $message');
    }

    final body = json['body'];
    final items = body is Map<String, Object?> ? body['items'] : null;
    if (items is! List) return const [];
    return [
      for (final item in items)
        if (item is Map<String, Object?>) item,
    ];
  }

  /// 숫자나 숫자로 된 글자를 숫자로 바꾼다.
  static double? _number(Object? value) => switch (value) {
    final num number => number.toDouble(),
    final String text => double.tryParse(text),
    _ => null,
  };

  /// 두 좌표 사이의 거리(미터). 가까운 거리라 평면으로 계산한다.
  static double _distance(double lat1, double lon1, double lat2, double lon2) {
    const metersPerDegree = 111320.0;
    final dy = (lat2 - lat1) * metersPerDegree;
    final dx = (lon2 - lon1) * metersPerDegree * math.cos(lat1 * math.pi / 180);
    return math.sqrt(dx * dx + dy * dy);
  }
}
