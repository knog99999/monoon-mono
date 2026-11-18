import 'dart:async';
import 'dart:ui';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:h3_flutter/h3_flutter.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/failures/locate_failure.dart';
import 'package:monoon/domain/repositories/place_locator.dart';

/// 칸의 크기를 정하는 H3 단계. 전국에 같은 단계를 쓴다.
const int cellResolution = 8;

/// 동 이름을 알 수 없을 때 대신 보여주는 이름.
const String unknownAreaName = '내 동네';

/// 좌표가 속한 칸을 구분하는 값을 돌려준다.
typedef CellOf = Future<String> Function(double latitude, double longitude);

/// 좌표가 있는 곳의 동 이름을 돌려준다. 알 수 없으면 null이다.
typedef AreaNameOf =
    Future<String?> Function(double latitude, double longitude);

/// 기기의 위치로 내가 있는 칸을 알아낸다.
///
/// 좌표는 이 안에서만 쓴다. 밖으로는 칸과 동 이름만 내보낸다.
class DevicePlaceLocator implements PlaceLocator {
  DevicePlaceLocator({
    GeolocatorPlatform? geolocator,
    CellOf? cellOf,
    AreaNameOf? areaNameOf,
  }) : _geolocator = geolocator ?? GeolocatorPlatform.instance,
       _cellOf = cellOf ?? h3CellOf,
       _areaNameOf = areaNameOf ?? deviceAreaNameOf;

  final GeolocatorPlatform _geolocator;
  final CellOf _cellOf;
  final AreaNameOf _areaNameOf;

  @override
  Future<MyPlace> locate({bool askPermission = true}) async {
    final String cellId;
    String? areaName;
    try {
      final position = await _position(askPermission: askPermission);
      cellId = await _cellOf(position.latitude, position.longitude);
      try {
        areaName = await _areaNameOf(position.latitude, position.longitude);
      } on Exception {
        // 동 이름을 몰라도 칸은 알았으니 지도를 보여줄 수 있다.
        areaName = null;
      }
    } on LocateException {
      rethrow;
    } on Exception {
      throw const LocateException(LocateProblem.failed);
    }

    final name = areaName ?? unknownAreaName;
    // 칸 이름 규칙이 정해질 때까지 칸 이름으로 동 이름을 쓴다.
    return MyPlace(cellId: cellId, cellName: name, areaName: name);
  }

  Future<Position> _position({required bool askPermission}) async {
    if (!await _geolocator.isLocationServiceEnabled()) {
      throw const LocateException(LocateProblem.serviceOff);
    }

    var permission = await _geolocator.checkPermission();
    if (permission == LocationPermission.denied && askPermission) {
      permission = await _geolocator.requestPermission();
    }
    switch (permission) {
      case LocationPermission.denied:
        throw const LocateException(LocateProblem.permissionDenied);
      case LocationPermission.deniedForever:
        throw const LocateException(LocateProblem.permissionBlocked);
      case LocationPermission.unableToDetermine:
        throw const LocateException(LocateProblem.failed);
      case LocationPermission.whileInUse || LocationPermission.always:
        break;
    }

    return _geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  @override
  Future<void> openSettings(LocateProblem problem) async {
    try {
      if (problem == LocateProblem.serviceOff) {
        await _geolocator.openLocationSettings();
      } else {
        await _geolocator.openAppSettings();
      }
    } on Exception {
      // 설정을 열지 못해도 안내 화면은 그대로 남아 있다.
    }
  }
}

H3? _h3;

/// H3로 좌표가 속한 칸을 구한다.
Future<String> h3CellOf(double latitude, double longitude) async {
  final h3 = _h3 ??= await const H3Factory().load();
  final cell = h3.geoToCell(
    GeoCoord(lat: latitude, lon: longitude),
    cellResolution,
  );
  return cell.toRadixString(16);
}

/// 칸의 가운데 좌표. 칸을 구분하는 값이 H3 값이 아니면 [FormatException]을 던진다.
Future<({double latitude, double longitude})> h3CenterOf(String cellId) async {
  final h3 = _h3 ??= await const H3Factory().load();
  final center = h3.cellToGeo(BigInt.parse(cellId, radix: 16));
  return (latitude: center.lat, longitude: center.lon);
}

/// 기기의 주소 변환 기능으로 동 이름을 구한다.
Future<String?> deviceAreaNameOf(double latitude, double longitude) async {
  final placemarks = await Geocoding(
    locale: const Locale('ko', 'KR'),
  ).placemarkFromCoordinates(latitude, longitude);

  return areaNameFrom([
    for (final placemark in placemarks)
      (
        subLocality: placemark.subLocality,
        thoroughfare: placemark.thoroughfare,
        street: placemark.street,
        locality: placemark.locality,
      ),
  ]);
}

/// 주소 하나에서 동 이름을 찾는 데 쓰는 조각들.
typedef AddressParts = ({
  String? subLocality,
  String? thoroughfare,
  String? street,
  String? locality,
});

final _dong = RegExp(r'^[가-힣0-9·.]+(동|가|읍|면|리)$');
final _gu = RegExp(r'^[가-힣]+(구|군|시)$');

/// 기기가 알려준 주소들에서 동 이름을 고른다. 앞에 있는 주소일수록 정확하다.
///
/// 기기마다 동 이름이 들어 있는 자리가 다르다. 아이폰은 `subLocality`에,
/// 안드로이드는 `thoroughfare`나 `street`에 들어 있는 일이 많고, 도로명 주소에는
/// 아예 없기도 하다. 그래서 자리를 믿지 않고, 받은 주소를 모두 살펴 동 이름처럼
/// 생긴 조각을 찾는다.
///
/// 동 이름이 없으면 구나 시 이름을 쓰고, 그것도 없으면 받은 지역 이름을 그대로 쓴다.
/// 아무것도 없으면 null을 돌려준다.
String? areaNameFrom(List<AddressParts> addresses) {
  final words = [
    for (final address in addresses)
      for (final part in [
        address.subLocality,
        address.thoroughfare,
        address.street,
      ])
        ...?part?.trim().split(RegExp(r'\s+')),
  ].where((word) => word.isNotEmpty).toList();

  for (final pattern in [_dong, _gu]) {
    for (final word in words) {
      if (pattern.hasMatch(word)) return word;
    }
  }

  for (final address in addresses) {
    for (final part in [address.subLocality, address.locality]) {
      final name = part?.trim() ?? '';
      if (name.isNotEmpty) return name;
    }
  }
  return null;
}
