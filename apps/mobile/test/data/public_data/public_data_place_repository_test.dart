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

/// 실제 응답처럼 좌표를 숫자로 준다. [asText]면 글자로 준다.
Map<String, Object?> _store(
  String name, {
  required double lat,
  required double lon,
  String? branch,
  String category = '카페',
  String id = 'MA0101',
  bool asText = false,
}) => {
  'bizesId': id,
  'bizesNm': name,
  'brchNm': branch ?? '',
  'indsSclsNm': category,
  'lat': asText ? '$lat' : lat,
  'lon': asText ? '$lon' : lon,
};

/// 업종 대분류 코드마다 다른 응답을 주는 가짜 서버.
MockClient _byCategory(Map<String, http.Response Function()> replies) =>
    MockClient((request) async {
      final reply = replies[request.url.queryParameters['indsLclsCd']];
      return reply == null ? _reply(null) : reply();
    });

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
  test('칸 가운데를 중심으로, 사람이 찾아가는 업종마다 반경 안의 가게를 모두 인증키와 함께 JSON으로 묻는다', () async {
    final asked = <Uri>[];
    final repository = _repository(
      MockClient((request) async {
        asked.add(request.url);
        return _reply(const []);
      }),
    );

    await repository.nearby('my-cell');

    // 음식, 소매, 예술·스포츠, 숙박. 사무실이나 부동산은 묻지 않는다.
    expect(asked.map((uri) => uri.queryParameters['indsLclsCd']), [
      'I2',
      'G2',
      'R1',
      'I1',
    ]);
    for (final uri in asked) {
      expect(uri.host, 'apis.data.go.kr');
      expect(uri.path, '/B553077/api/open/sdsc2/storeListInRadius');
      expect(uri.queryParameters, {
        // 인증키에 든 특수 문자는 주소에서 깨지지 않게 그대로 넘어간다.
        'serviceKey': 'abc+/=키',
        'pageNo': '1',
        // 가까운 순으로 주지 않으므로, 일부만 받지 않고 반경 안의 가게를 모두 받는다.
        'numOfRows': '1000',
        'radius': '500',
        'cx': '${_center.longitude}',
        'cy': '${_center.latitude}',
        'indsLclsCd': uri.queryParameters['indsLclsCd'],
        'type': 'json',
      });
    }
  });

  test(
    '여러 업종의 가게를 모아 칸 가운데에서 가까운 순으로 이름, 지점명, 업종, 가게가 있는 칸과 함께 돌려준다',
    () async {
      final repository = _repository(
        _byCategory({
          // 실제 응답처럼 가까운 순이 아니게 준다.
          'I2': () => _reply([
            _store('먼 빵집', lat: 37.5480, lon: 127.0560, category: '빵/도넛'),
            _store(
              '가까운 카페',
              lat: 37.5446,
              lon: 127.0561,
              branch: '성수점',
              id: 'MA0202',
            ),
          ]),
          'G2': () => _reply([
            _store(
              '중간 꽃집',
              lat: 37.5460,
              lon: 127.0560,
              category: '꽃집',
              id: 'MA0303',
              asText: true,
            ),
          ]),
        }),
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
          id: 'semas-MA0303',
          name: '중간 꽃집',
          category: '꽃집',
          cellId: 'cell-37.5460',
        ),
        const PlaceTag(
          id: 'semas-MA0101',
          name: '먼 빵집',
          category: '빵/도넛',
          cellId: 'cell-37.5480',
        ),
      ]);
    },
  );

  test('이름이나 좌표가 없는 가게는 빼고, 같은 가게는 한 번만 둔다', () async {
    final repository = _repository(
      _byCategory({
        'I2': () => _reply([
          {'bizesId': 'a', 'bizesNm': '좌표 없음'},
          {'bizesId': 'b', 'bizesNm': '  ', 'lat': 37.5, 'lon': 127.0},
          _store('남는 가게', lat: 37.5446, lon: 127.0561),
        ]),
        'G2': () => _reply([_store('남는 가게', lat: 37.5446, lon: 127.0561)]),
      }),
    );

    expect((await repository.nearby('my-cell')).map((p) => p.name), ['남는 가게']);
  });

  test('둘레에 가게가 없으면(03) 빈 목록을 돌려준다', () async {
    final repository = _repository(MockClient((_) async => _reply(null)));

    expect(await repository.nearby('my-cell'), isEmpty);
  });

  group('찾지 못하면 PlaceSearchException을 던진다', () {
    test('업종 하나라도 찾지 못한 경우', () {
      final repository = _repository(
        MockClient(
          (request) async => request.url.queryParameters['indsLclsCd'] == 'R1'
              ? http.Response('', 500)
              : _reply(const []),
        ),
      );
      expect(
        repository.nearby('my-cell'),
        throwsA(isA<PlaceSearchException>()),
      );
    });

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
