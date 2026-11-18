import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/cell_grid.dart';
import 'package:monoon/domain/entities/hex_offset.dart';

/// 두 좌표 사이의 땅 위 거리(미터). 가까운 거리라 평면으로 계산한다.
double _meters(
  ({double latitude, double longitude}) a,
  ({double latitude, double longitude}) b,
) {
  const perDegree = 111320.0;
  final dy = (b.latitude - a.latitude) * perDegree;
  final dx =
      (b.longitude - a.longitude) *
      perDegree *
      math.cos(a.latitude * math.pi / 180);
  return math.sqrt(dx * dx + dy * dy);
}

void main() {
  const grid = CellGrid();
  const seongsu = (latitude: 37.5445, longitude: 127.0560);

  test('좌표가 속한 칸의 가운데를 다시 칸으로 바꾸면 같은 칸이다', () {
    final id = grid.cellIdAt(seongsu.latitude, seongsu.longitude);
    final center = grid.centerOf(id);

    expect(grid.cellIdAt(center.latitude, center.longitude), id);
    // 내 위치는 내 칸 가운데에서 칸 반지름보다 가깝다.
    expect(_meters(seongsu, center), lessThan(470));
  });

  test('칸 번호는 앞에 격자 판을 붙인 축 좌표 두 개다', () {
    final id = grid.cellIdAt(seongsu.latitude, seongsu.longitude);

    expect(id, matches(RegExp(r'^g1_-?\d+_-?\d+$')));
  });

  test('서울에서 한 변은 약 460m이고, 위도에 따라 제주는 길고 북쪽은 짧다', () {
    expect(grid.edgeMetersAt(37.5), closeTo(460, 1));
    expect(grid.edgeMetersAt(33.5), closeTo(484, 1));
    expect(grid.edgeMetersAt(38.6), closeTo(453, 1));
  });

  test('이웃 칸은 화면의 칸 자리와 같은 방향에 있다', () {
    final id = grid.cellIdAt(seongsu.latitude, seongsu.longitude);
    final center = grid.centerOf(id);
    ({double latitude, double longitude}) at(HexOffset offset) =>
        grid.centerOf(grid.neighborOf(id, offset));

    final northWest = at(HexOffset.northWest);
    expect(northWest.latitude, greaterThan(center.latitude));
    expect(northWest.longitude, lessThan(center.longitude));

    final east = at(HexOffset.east);
    expect(east.latitude, closeTo(center.latitude, 1e-9));
    expect(east.longitude, greaterThan(center.longitude));

    final southEast = at(HexOffset.southEast);
    expect(southEast.latitude, lessThan(center.latitude));
    expect(southEast.longitude, greaterThan(center.longitude));

    // 맞닿은 칸의 가운데는 한 변의 √3배 거리에 있다.
    final edge = grid.edgeMetersAt(center.latitude);
    for (final offset in [
      HexOffset.northWest,
      HexOffset.northEast,
      HexOffset.west,
      HexOffset.east,
      HexOffset.southWest,
      HexOffset.southEast,
    ]) {
      expect(
        _meters(center, at(offset)),
        closeTo(edge * math.sqrt(3), 2),
        reason: '$offset',
      );
    }
  });

  test('두 칸 사이의 자리는 이웃 칸을 거꾸로 구한 것이다', () {
    final id = grid.cellIdAt(seongsu.latitude, seongsu.longitude);

    for (final offset in HexOffset.disk(2)) {
      expect(grid.offsetBetween(id, grid.neighborOf(id, offset)), offset);
    }
  });

  test('어느 좌표든 가운데가 가장 가까운 칸에 속한다', () {
    final random = math.Random(7);
    for (var i = 0; i < 2000; i++) {
      final point = (
        latitude: 33.1 + random.nextDouble() * 5.5,
        longitude: 124.6 + random.nextDouble() * 7.3,
      );
      final id = grid.cellIdAt(point.latitude, point.longitude);
      final mine = _meters(point, grid.centerOf(id));
      for (final offset in HexOffset.disk(1)) {
        if (offset == HexOffset.center) continue;
        final other = _meters(
          point,
          grid.centerOf(grid.neighborOf(id, offset)),
        );
        expect(mine, lessThanOrEqualTo(other + 0.01), reason: '$point');
      }
    }
  });

  test('칸 번호가 아니면 FormatException을 던진다', () {
    expect(() => grid.centerOf('8830e1d8c9fffff'), throwsFormatException);
    expect(() => grid.centerOf('g1_3'), throwsFormatException);
    expect(() => grid.centerOf('g2_1_2'), throwsFormatException);
  });
}
