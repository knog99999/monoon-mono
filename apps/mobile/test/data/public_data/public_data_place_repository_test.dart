import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:monoon/data/public_data/public_data_place_repository.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/domain/repositories/place_repository.dart';

const _center = (latitude: 37.5445, longitude: 127.0560);

/// 상가정보 응답 하나. [items]가 없으면 결과 없음(03)으로 답한다.
http.Response _reply(List<Map<String, Object?>>? items, {String? code}) =>
    http.Response.bytes(
      utf8.encode(
        jsonEncode({
          'header': {
            'resultCode': code ?? (items == null ? '03' : '00'),
            'resultMsg': code == null ? 'NORMAL SERVICE' : 'SERVICE ERROR',
          },
          'body': {'items': ?items, 'totalCount': items?.length ?? 0},
        }),
      ),
      200,
      headers: {'content-type': 'application/json'},
    );

Map<String, Object?> _store(
  String name, {
  required double lat,
  required double lon,
  String? branch,
  String category = '카페',
  String id = 'MA0101',
}) => {
  'bizesId': id,
  'bizesNm': name,
  'brchNm': ?branch,
  'indsSclsNm': category,
  // 실제 응답처럼 좌표를 글자로 준다.
  'lat': '$lat',
  'lon': '$lon',
};

PublicDataPlaceRepository _repository(
  MockClient client, {
  Future<({double latitude, double longitude})> Function(String)? centerOf,
}) => PublicDataPlaceRepository(
  serviceKey: 'abc+/=키',
  client: client,
  centerOf: centerOf ?? (_) async => _center,
  // 좌표마다 다른 칸이 나오게, 위도로 칸 번호를 흉내 낸다.
  cellOf: (lat, lon) async => 'cell-${lat.toStringAsFixed(4)}',
);

void main() {
  test('칸 가운데를 중심으로 반경 안의 가게를 인증키와 함께 JSON으로 묻는다', () async {
    late Uri asked;
    final repository = _repository(
      MockClient((request) async {
        asked = request.url;
        return _reply(const []);
      }),
    );

    await repository.nearby('my-cell');

    expect(asked.host, 'apis.data.go.kr');
    expect(asked.path, '/B553077/api/open/sdsc2/storeListInRadius');
    expect(asked.queryParameters, {
      // 인증키에 든 특수 문자는 주소에서 깨지지 않게 그대로 넘어간다.
      'serviceKey': 'abc+/=키',
      'pageNo': '1',
      'numOfRows': '300',
      'radius': '500',
      'cx': '${_center.longitude}',
      'cy': '${_center.latitude}',
      'type': 'json',
    });
  });

  test('가게를 칸 가운데에서 가까운 순으로 이름, 지점명, 업종, 가게가 있는 칸과 함께 돌려준다', () async {
    final repository = _repository(
      MockClient(
        (_) async => _reply([
          _store('먼 빵집', lat: 37.5480, lon: 127.0560, category: '빵/도넛'),
          _store(
            '가까운 카페',
            lat: 37.5446,
            lon: 127.0561,
            branch: '성수점',
            id: 'MA0202',
          ),
        ]),
      ),
    );

    final places = await repository.nearby('my-cell');

    expect(places, [
      const PlaceTag(
        id: 'semas-MA0202',
        name: '가까운 카페 성수점',
        category: '카페',
        cellId: 'cell-37.5446',
      ),
      const PlaceTag(
        id: 'semas-MA0101',
        name: '먼 빵집',
        category: '빵/도넛',
        cellId: 'cell-37.5480',
      ),
    ]);
  });

  test('이름이나 좌표가 없는 가게는 뺀다', () async {
    final repository = _repository(
      MockClient(
        (_) async => _reply([
          {'bizesId': 'a', 'bizesNm': '좌표 없음'},
          {'bizesId': 'b', 'bizesNm': '  ', 'lat': '37.5', 'lon': '127.0'},
          _store('남는 가게', lat: 37.5446, lon: 127.0561),
        ]),
      ),
    );

    expect((await repository.nearby('my-cell')).map((p) => p.name), ['남는 가게']);
  });

  test('둘레에 가게가 없으면(03) 빈 목록을 돌려준다', () async {
    final repository = _repository(MockClient((_) async => _reply(null)));

    expect(await repository.nearby('my-cell'), isEmpty);
  });

  group('찾지 못하면 PlaceSearchException을 던진다', () {
    test('서비스 오류 코드', () {
      final repository = _repository(
        MockClient((_) async => _reply(const [], code: '30')),
      );
      expect(
        repository.nearby('my-cell'),
        throwsA(isA<PlaceSearchException>()),
      );
    });

    test('인증키가 틀려 XML 오류가 오는 경우', () {
      final repository = _repository(
        MockClient(
          (_) async => http.Response(
            '<OpenAPI_ServiceResponse><cmmMsgHeader>'
            '<returnAuthMsg>SERVICE_KEY_IS_NOT_REGISTERED_ERROR</returnAuthMsg>'
            '</cmmMsgHeader></OpenAPI_ServiceResponse>',
            200,
          ),
        ),
      );
      expect(
        repository.nearby('my-cell'),
        throwsA(isA<PlaceSearchException>()),
      );
    });

    test('응답 코드가 200이 아닌 경우', () {
      final repository = _repository(
        MockClient((_) async => http.Response('', 500)),
      );
      expect(
        repository.nearby('my-cell'),
        throwsA(isA<PlaceSearchException>()),
      );
    });

    test('연결하지 못한 경우', () {
      final repository = _repository(
        MockClient((_) async => throw http.ClientException('끊김')),
      );
      expect(
        repository.nearby('my-cell'),
        throwsA(isA<PlaceSearchException>()),
      );
    });

    test('칸 번호로 위치를 알 수 없는 경우(예시 칸)', () {
      final repository = _repository(
        MockClient((_) async => _reply(const [])),
        centerOf: (_) async => throw const FormatException(),
      );
      expect(
        repository.nearby('sample-center'),
        throwsA(isA<PlaceSearchException>()),
      );
    });
  });
}
