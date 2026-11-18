import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:monoon/data/device/device_place_locator.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/repositories/place_repository.dart';

/// 칸의 가운데 좌표를 돌려준다.
typedef CellCenterOf =
    Future<({double latitude, double longitude})> Function(String cellId);

/// 공공데이터포털에서 칸 둘레의 가게와 명소를 찾는다.
///
/// - 가게: 소상공인시장진흥공단 상가(상권)정보. 사람이 찾아가는 업종([categories])만,
///   칸 가운데에서 반경 안의 가게를 모두 받아 앱에서 가까운 순으로 줄 세운다.
///   상가정보는 가까운 순으로 주지 않아서 일부만 받으면 바로 옆 가게가 빠진다.
/// - 명소: 한국관광공사 국문 관광정보 서비스. 위치 기반 조회가 큰 공원이나 궁궐을 빠뜨려서,
///   둘레 가게가 있는 구의 목록을 받아 앱에서 거리로 거른다. 구의 목록은 한 번만 받는다.
/// - 내 정확한 좌표 대신 칸의 가운데를 기준으로 찾는다.
/// - 두 데이터 모두 이용허락범위에 제한이 없어, 장소 이름과 칸을 영상과 함께 저장해도 된다.
/// - 인증키는 공공데이터포털의 "일반 인증키(Decoding)"를 그대로 넘긴다. 두 서비스에 같은 키를 쓴다.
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
    this.landmarkRadiusMeters = 2000,
    this.landmarkTypes = defaultLandmarkTypes,
    this.maxDistricts = 3,
    this.storeLifetime = const Duration(minutes: 30),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _client = client ?? http.Client(),
       _centerOf = centerOf ?? gridCenterOf,
       _cellOf = cellOf ?? gridCellOf;

  /// 반경 안의 상가업소를 돌려주는 주소.
  static final storeEndpoint = Uri.parse(
    'https://apis.data.go.kr/B553077/api/open/sdsc2/storeListInRadius',
  );

  /// 구 단위 관광정보를 돌려주는 주소.
  static final landmarkEndpoint = Uri.parse(
    'https://apis.data.go.kr/B551011/KorService2/areaBasedList2',
  );

  final String _serviceKey;
  final DateTime Function() _clock;
  final http.Client _client;
  final CellCenterOf _centerOf;
  final CellOf _cellOf;

  /// 칸 가운데에서 가게를 찾을 반경. 칸 한 변이 약 460m라 칸 전체가 들어간다.
  final int radiusMeters;

  /// 한 번 물을 때 받아 올 가장 많은 수. 성수동 반경 500m의 음식점이 600개쯤이다.
  final int maxRows;

  /// 받아 올 상가정보 업종 대분류 코드.
  final List<String> categories;

  /// 사람이 찾아가 영상에 붙일 만한 업종 대분류. 음식, 소매, 예술·스포츠, 숙박.
  static const defaultCategories = ['I2', 'G2', 'R1', 'I1'];

  /// 칸 가운데에서 명소를 찾을 거리. 공원처럼 넓은 곳은 등록된 지점이 멀 수 있다.
  final int landmarkRadiusMeters;

  /// 받아 올 관광정보 종류. 코드 → 보여줄 이름.
  final Map<String, String> landmarkTypes;

  /// 관광지, 문화시설, 레포츠.
  static const defaultLandmarkTypes = {'12': '관광지', '14': '문화시설', '28': '레포츠'};

  /// 명소를 받아 올 가장 많은 구 수. 둘레 가게가 많은 구부터 고른다.
  final int maxDistricts;

  /// 칸마다 받아 온 가게를 다시 묻지 않고 쓰는 시간.
  ///
  /// 상가정보 개발계정은 짧은 시간에 10번 넘게 물으면 잠시 막힌다(429).
  /// 장소 고르는 화면을 닫았다 다시 열 때마다 묻지 않도록 기억해 둔다.
  final Duration storeLifetime;

  /// 칸마다 받아 온 가게와 받은 시각. 받지 못한 것은 기억하지 않는다.
  final Map<String, ({DateTime at, List<Map<String, Object?>> stores})>
  _storeCache = {};

  /// 구와 종류마다 받아 온 명소. 자주 바뀌지 않아서 앱을 실행하는 동안 한 번만 받는다.
  final Map<String, Future<List<Map<String, Object?>>>> _landmarkCache = {};

  @override
  Future<NearbyPlaces> nearby(String cellId) async {
    final ({double latitude, double longitude}) center;
    try {
      center = await _centerOf(cellId);
    } on FormatException {
      throw const PlaceSearchException('칸 번호로 위치를 알 수 없다');
    }

    final stores = await _storesNear(cellId, center);

    return (
      landmarks: await _landmarksNear(center, _districtsOf(stores)),
      stores: await _sorted(center, [
        for (final store in stores)
          (
            id: 'semas-${store['bizesId']}',
            name: _joined(store['bizesNm'], store['brchNm']),
            category: _text(store['indsSclsNm']),
            latitude: _number(store['lat']),
            longitude: _number(store['lon']),
          ),
      ]),
    );
  }

  /// 칸 [cellId]의 가운데 [center]에서 반경 안의 가게. [storeLifetime] 동안은 다시 묻지 않는다.
  Future<List<Map<String, Object?>>> _storesNear(
    String cellId,
    ({double latitude, double longitude}) center,
  ) async {
    final cached = _storeCache[cellId];
    if (cached != null && _clock().difference(cached.at) < storeLifetime) {
      return cached.stores;
    }
    final stores = [
      for (final found in await Future.wait([
        for (final category in categories) _storesIn(center, category),
      ]))
        ...found,
    ];
    _storeCache[cellId] = (at: _clock(), stores: stores);
    return stores;
  }

  /// [center]에서 반경 안에 있는 상가정보 업종 [category]의 가게.
  Future<List<Map<String, Object?>>> _storesIn(
    ({double latitude, double longitude}) center,
    String category,
  ) async {
    final json = await _get(
      storeEndpoint.replace(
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
      ),
    );

    final header = json['header'];
    final code = header is Map<String, Object?> ? header['resultCode'] : null;
    // 03: 찾은 결과가 없다.
    if (code == '03') return const [];
    if (code != '00') {
      final message = header is Map<String, Object?>
          ? header['resultMsg']
          : null;
      throw PlaceSearchException('상가정보 결과 코드 $code: $message');
    }
    final body = json['body'];
    return _maps(body is Map<String, Object?> ? body['items'] : null);
  }

  /// 둘레 가게가 많은 구부터 [maxDistricts]개. 구 코드는 시도 2자리와 시군구 3자리다.
  List<String> _districtsOf(List<Map<String, Object?>> stores) {
    final counts = <String, int>{};
    for (final store in stores) {
      final code = store['signguCd'];
      if (code is String && code.length == 5) {
        counts[code] = (counts[code] ?? 0) + 1;
      }
    }
    final sorted = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return sorted.take(maxDistricts).toList();
  }

  /// [districts] 구의 명소 가운데 [center]에서 [landmarkRadiusMeters] 안의 곳.
  ///
  /// 명소를 받지 못해도 가게는 보여줄 수 있으니, 실패하면 빈 목록을 돌려준다.
  Future<List<PlaceTag>> _landmarksNear(
    ({double latitude, double longitude}) center,
    List<String> districts,
  ) async {
    final List<List<Map<String, Object?>>> found;
    try {
      found = await Future.wait([
        for (final district in districts)
          for (final type in landmarkTypes.keys) _landmarksIn(district, type),
      ]);
    } on PlaceSearchException {
      return const [];
    }

    final seen = <String>{};
    final sorted = await _sorted(center, [
      for (final landmark in found.expand((list) => list))
        if (seen.add('${landmark['contentid']}'))
          (
            id: 'tour-${landmark['contentid']}',
            name: _text(landmark['title']),
            category: landmarkTypes[landmark['contenttypeid']],
            latitude: _number(landmark['mapy']),
            longitude: _number(landmark['mapx']),
          ),
    ], within: landmarkRadiusMeters);
    return sorted;
  }

  /// 구 [district]의 관광정보 종류 [type] 목록. 한 번 받은 것은 다시 받지 않는다.
  Future<List<Map<String, Object?>>> _landmarksIn(
    String district,
    String type,
  ) {
    final key = '$district/$type';
    final cached = _landmarkCache[key];
    if (cached != null) return cached;

    final request = _fetchLandmarks(district, type);
    _landmarkCache[key] = request;
    // 실패한 것은 기억하지 않고, 다음에 다시 받는다.
    unawaited(
      request.catchError((Object _) {
        _landmarkCache.remove(key);
        return const <Map<String, Object?>>[];
      }),
    );
    return request;
  }

  Future<List<Map<String, Object?>>> _fetchLandmarks(
    String district,
    String type,
  ) async {
    final json = await _get(
      landmarkEndpoint.replace(
        queryParameters: {
          'serviceKey': _serviceKey,
          'MobileOS': 'ETC',
          'MobileApp': 'monoon',
          '_type': 'json',
          'pageNo': '1',
          'numOfRows': '$maxRows',
          'lDongRegnCd': district.substring(0, 2),
          'lDongSignguCd': district.substring(2),
          'contentTypeId': type,
        },
      ),
    );

    final response = json['response'];
    if (response is! Map<String, Object?>) {
      throw const PlaceSearchException('관광정보 응답을 알아볼 수 없다');
    }
    final header = response['header'];
    final code = header is Map<String, Object?> ? header['resultCode'] : null;
    if (code != '0000') {
      throw PlaceSearchException('관광정보 결과 코드 $code');
    }
    final body = response['body'];
    // 결과가 없으면 items가 빈 글자로 온다.
    final items = body is Map<String, Object?> ? body['items'] : null;
    if (items is! Map<String, Object?>) return const [];
    return _maps(items['item']);
  }

  /// 주소를 불러 JSON으로 읽는다. 연결, 응답 코드, JSON이 아닌 응답은 모두 실패로 친다.
  Future<Map<String, Object?>> _get(Uri uri) async {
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
      // 인증키가 틀리면 JSON이 아니라 XML 오류가 오기도 한다.
      throw const PlaceSearchException('알아볼 수 없는 응답');
    }
    if (json is! Map<String, Object?>) {
      throw const PlaceSearchException('알아볼 수 없는 응답');
    }
    return json;
  }

  /// 이름과 좌표가 있는 곳만 [center]에서 가까운 순으로 장소로 바꾼다.
  /// [within]이 있으면 그 거리 안의 곳만 남긴다.
  Future<List<PlaceTag>> _sorted(
    ({double latitude, double longitude}) center,
    List<
      ({
        String id,
        String? name,
        String? category,
        double? latitude,
        double? longitude,
      })
    >
    candidates, {
    int? within,
  }) async {
    final places = <({PlaceTag place, double distance})>[];
    final seen = <String>{};
    for (final candidate in candidates) {
      final (:id, :name, :category, :latitude, :longitude) = candidate;
      if (name == null || latitude == null || longitude == null) continue;
      if (!seen.add(id)) continue;
      final distance = _distance(
        center.latitude,
        center.longitude,
        latitude,
        longitude,
      );
      if (within != null && distance > within) continue;
      places.add((
        place: PlaceTag(
          id: id,
          name: name,
          category: category,
          cellId: await _cellOf(latitude, longitude),
        ),
        distance: distance,
      ));
    }
    places.sort((a, b) => a.distance.compareTo(b.distance));
    return [for (final entry in places) entry.place];
  }

  /// 목록이거나 하나뿐인 항목을 항목 목록으로 바꾼다.
  static List<Map<String, Object?>> _maps(Object? items) => switch (items) {
    final List<Object?> list => [
      for (final item in list)
        if (item is Map<String, Object?>) item,
    ],
    final Map<String, Object?> one => [one],
    _ => const [],
  };

  /// 앞뒤 빈칸을 뺀 글자. 비어 있으면 null이다.
  static String? _text(Object? value) {
    if (value is! String) return null;
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  /// 이름 뒤에 지점명을 붙인다.
  static String? _joined(Object? name, Object? branch) {
    final base = _text(name);
    final suffix = _text(branch);
    if (base == null) return null;
    return suffix == null ? base : '$base $suffix';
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
