import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:monoon/data/device/device_place_locator.dart';
import 'package:monoon/domain/failures/locate_failure.dart';

/// 기기의 위치 기능 대신 끼우는 가짜.
class _FakeGeolocator extends GeolocatorPlatform {
  bool serviceEnabled = true;

  /// 지금의 권한 상태.
  LocationPermission permission = LocationPermission.whileInUse;

  /// 권한을 물었을 때 사용자가 고르는 답.
  LocationPermission answer = LocationPermission.whileInUse;

  /// 값이 있으면 위치를 가져오다가 이것을 던진다.
  Object? positionError;

  int requested = 0;
  int positions = 0;
  final List<String> opened = [];

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    requested++;
    return permission = answer;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positions++;
    final error = positionError;
    if (error != null) throw error;
    return Position(
      latitude: 37.5446,
      longitude: 127.0557,
      timestamp: DateTime(2026, 11, 17),
      accuracy: 10,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  @override
  Future<bool> openAppSettings() async {
    opened.add('app');
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    opened.add('location');
    return true;
  }
}

Matcher _throwsProblem(LocateProblem problem) => throwsA(
  isA<LocateException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  late _FakeGeolocator geolocator;
  final asked = <(double, double)>[];

  DevicePlaceLocator locator({
    Future<String> Function(double, double)? cellOf,
    Future<String?> Function(double, double)? areaNameOf,
  }) => DevicePlaceLocator(
    geolocator: geolocator,
    cellOf:
        cellOf ??
        (latitude, longitude) async {
          asked.add((latitude, longitude));
          return 'cell-1';
        },
    areaNameOf: areaNameOf ?? (latitude, longitude) async => '성수동2가',
  );

  setUp(() {
    geolocator = _FakeGeolocator();
    asked.clear();
  });

  group('내가 있는 곳', () {
    test('위치가 속한 칸과 동 이름을 알려준다', () async {
      final place = await locator().locate();

      expect(place.cellId, 'cell-1');
      expect(place.areaName, '성수동2가');
      expect(asked, [(37.5446, 127.0557)]);
    });

    test('칸 이름 규칙이 정해질 때까지 칸 이름으로 동 이름을 쓴다', () async {
      final place = await locator().locate();

      expect(place.cellName, '성수동2가');
    });

    test('동 이름을 알 수 없으면 "내 동네"라고 한다', () async {
      final place = await locator(
        areaNameOf: (latitude, longitude) async => null,
      ).locate();

      expect(place.cellId, 'cell-1');
      expect(place.areaName, '내 동네');
      expect(place.cellName, '내 동네');
    });

    test('동 이름을 알아내다 실패해도 칸은 알려준다', () async {
      final place = await locator(
        areaNameOf: (latitude, longitude) async => throw Exception('연결 안 됨'),
      ).locate();

      expect(place.cellId, 'cell-1');
      expect(place.areaName, '내 동네');
    });
  });

  group('위치 권한', () {
    test('이미 허용했으면 다시 묻지 않는다', () async {
      await locator().locate();

      expect(geolocator.requested, 0);
    });

    test('아직 묻지 않았으면 묻고, 허용하면 위치를 알아낸다', () async {
      geolocator.permission = LocationPermission.denied;
      geolocator.answer = LocationPermission.whileInUse;

      final place = await locator().locate();

      expect(geolocator.requested, 1);
      expect(place.cellId, 'cell-1');
    });

    test('물었는데 허용하지 않으면 위치를 가져오지 않는다', () async {
      geolocator.permission = LocationPermission.denied;
      geolocator.answer = LocationPermission.denied;

      await expectLater(
        locator().locate(),
        _throwsProblem(LocateProblem.permissionDenied),
      );
      expect(geolocator.positions, 0);
    });

    test('묻지 말라고 하면 권한이 없어도 묻지 않고 허용하지 않았다고 알린다', () async {
      geolocator.permission = LocationPermission.denied;

      await expectLater(
        locator().locate(askPermission: false),
        _throwsProblem(LocateProblem.permissionDenied),
      );
      expect(geolocator.requested, 0);
      expect(geolocator.positions, 0);
    });

    test('묻지 말라고 해도 이미 허용했으면 위치를 알아낸다', () async {
      final place = await locator().locate(askPermission: false);

      expect(place.cellId, 'cell-1');
      expect(geolocator.requested, 0);
    });

    test('다시 물을 수 없으면 묻지 않고 그렇다고 알린다', () async {
      geolocator.permission = LocationPermission.deniedForever;

      await expectLater(
        locator().locate(),
        _throwsProblem(LocateProblem.permissionBlocked),
      );
      expect(geolocator.requested, 0);
      expect(geolocator.positions, 0);
    });

    test('묻는 자리에서 다시 묻지 않기를 고르면 그렇다고 알린다', () async {
      geolocator.permission = LocationPermission.denied;
      geolocator.answer = LocationPermission.deniedForever;

      await expectLater(
        locator().locate(),
        _throwsProblem(LocateProblem.permissionBlocked),
      );
    });
  });

  group('위치를 알 수 없을 때', () {
    test('위치 서비스가 꺼져 있으면 권한을 묻지 않고 그렇다고 알린다', () async {
      geolocator.serviceEnabled = false;
      geolocator.permission = LocationPermission.denied;

      await expectLater(
        locator().locate(),
        _throwsProblem(LocateProblem.serviceOff),
      );
      expect(geolocator.requested, 0);
    });

    test('위치를 가져오는 데 너무 오래 걸리면 찾지 못했다고 알린다', () async {
      geolocator.positionError = TimeoutException('너무 오래 걸림');

      await expectLater(
        locator().locate(),
        _throwsProblem(LocateProblem.failed),
      );
    });

    test('칸을 알아내지 못하면 찾지 못했다고 알린다', () async {
      await expectLater(
        locator(
          cellOf: (latitude, longitude) async => throw Exception('계산 실패'),
        ).locate(),
        _throwsProblem(LocateProblem.failed),
      );
    });
  });

  group('설정 열기', () {
    test('위치 서비스가 꺼져 있으면 기기의 위치 설정을 연다', () async {
      await locator().openSettings(LocateProblem.serviceOff);

      expect(geolocator.opened, ['location']);
    });

    test('권한 문제면 앱 설정을 연다', () async {
      await locator().openSettings(LocateProblem.permissionBlocked);

      expect(geolocator.opened, ['app']);
    });
  });

  group('주소에서 동 이름 고르기', () {
    AddressParts address({
      String? subLocality,
      String? thoroughfare,
      String? street,
      String? locality,
    }) => (
      subLocality: subLocality,
      thoroughfare: thoroughfare,
      street: street,
      locality: locality,
    );

    test('아이폰처럼 동 이름이 따로 오면 그것을 쓴다', () {
      expect(
        areaNameFrom([
          address(
            subLocality: '성수동2가',
            thoroughfare: '성수이로',
            street: '성수이로 118',
            locality: '서울특별시',
          ),
        ]),
        '성수동2가',
      );
    });

    test('안드로이드처럼 구 이름과 함께 오면 동 이름을 고른다', () {
      expect(
        areaNameFrom([
          address(
            subLocality: '성동구',
            thoroughfare: '성수동2가',
            street: '대한민국 서울특별시 성동구 성수동2가 300-1',
            locality: '서울특별시',
          ),
        ]),
        '성수동2가',
      );
    });

    test('전체 주소에만 동 이름이 있어도 찾아낸다', () {
      expect(
        areaNameFrom([
          address(
            thoroughfare: '판교역로',
            street: '대한민국 경기도 성남시 분당구 삼평동 681',
            locality: '성남시',
          ),
        ]),
        '삼평동',
      );
    });

    test('첫 주소가 도로명 주소여도 다른 주소에 동 이름이 있으면 그것을 쓴다', () {
      expect(
        areaNameFrom([
          address(
            subLocality: '분당구',
            thoroughfare: '판교역로',
            street: '대한민국 경기도 성남시 분당구 판교역로 235',
            locality: '성남시',
          ),
          address(
            subLocality: '분당구',
            street: '대한민국 경기도 성남시 분당구 삼평동',
            locality: '성남시',
          ),
        ]),
        '삼평동',
      );
    });

    test('동 이름이 여러 주소에 있으면 앞에 있는 주소의 것을 쓴다', () {
      expect(
        areaNameFrom([
          address(street: '서울특별시 성동구 성수동2가 300-1'),
          address(street: '서울특별시 성동구 성수동1가'),
        ]),
        '성수동2가',
      );
    });

    test('숫자가 붙은 동, 읍, 면, 리도 고른다', () {
      expect(areaNameFrom([address(subLocality: '역삼1동')]), '역삼1동');
      expect(areaNameFrom([address(street: '강원도 평창군 대관령면 횡계리')]), '대관령면');
      expect(areaNameFrom([address(street: '경기도 양평군 양평읍')]), '양평읍');
    });

    test('길 이름은 동 이름으로 쓰지 않는다', () {
      expect(
        areaNameFrom([address(thoroughfare: '성수이로', street: '성수이로 118')]),
        isNull,
      );
    });

    test('어느 주소에도 동 이름이 없으면 구나 시 이름을 쓴다', () {
      expect(
        areaNameFrom([
          address(subLocality: '성동구', thoroughfare: '성수이로', locality: '서울특별시'),
        ]),
        '성동구',
      );
    });

    test('한국 주소 모양이 아니면 받은 지역 이름을 그대로 쓴다', () {
      expect(
        areaNameFrom([address(subLocality: 'SoMa', locality: 'San Francisco')]),
        'SoMa',
      );
      expect(
        areaNameFrom([address(locality: 'San Francisco')]),
        'San Francisco',
      );
    });

    test('아무것도 없으면 알 수 없다고 한다', () {
      expect(areaNameFrom([]), isNull);
      expect(areaNameFrom([address()]), isNull);
      expect(areaNameFrom([address(subLocality: '  ', street: '')]), isNull);
    });
  });

  group('칸 격자', () {
    test('기기 위치로 찾은 칸과 장소 태그의 칸은 같은 격자의 칸 번호다', () async {
      final id = await gridCellOf(37.5445, 127.0560);
      expect(id, startsWith('g1_'));

      final center = await gridCenterOf(id);
      expect(await gridCellOf(center.latitude, center.longitude), id);
    });

    test('칸 번호가 아니면 가운데 좌표를 구할 때 FormatException을 던진다', () {
      expect(gridCenterOf('sample-center'), throwsFormatException);
    });
  });
}
