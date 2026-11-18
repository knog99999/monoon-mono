import 'dart:math' as math;

import 'package:monoon/domain/entities/hex_offset.dart';

/// 전국을 나눈 칸의 격자. 좌표를 칸으로, 칸을 가운데 좌표로 바꾼다.
///
/// 지도(웹 메르카토르)와 같은 좌표에서 나눈 반듯한 육각 격자다. 그래서 지도 위에서
/// 어디서나 같은 크기의 반듯한 육각형으로 보이고, 지도의 칸 경계와 정확히 맞는다.
/// 육각형은 꼭짓점이 위아래를 향하고, 축 좌표는 화면의 [HexOffset]과 같은 방향이다.
///
/// 서버도 같은 식으로 칸을 정한다. 식을 바꾸면 칸 번호의 판([version])을 올린다.
/// 규칙의 정본은 `docs/domain/concepts.md`의 "칸"이다.
class CellGrid {
  const CellGrid();

  /// 칸 번호의 판. 칸 번호 앞에 붙는다.
  static const version = 'g1';

  /// 메르카토르 좌표에서 한 변의 길이. 북위 37.5도(서울)에서 땅 위 약 460m다.
  static const edgeMercator = 580.0;

  /// 웹 메르카토르에서 쓰는 지구 반지름(미터).
  static const _earthRadius = 6378137.0;

  static final _sqrt3 = math.sqrt(3);

  /// 위도 [latitude]에서 한 변의 땅 위 길이(미터).
  double edgeMetersAt(double latitude) =>
      edgeMercator * math.cos(latitude * math.pi / 180);

  /// 좌표가 속한 칸의 번호.
  String cellIdAt(double latitude, double longitude) {
    final (x, y) = _project(latitude, longitude);
    // 화면처럼 아래쪽을 +로 둔다.
    final down = -y;
    final q = (_sqrt3 / 3 * x - down / 3) / edgeMercator;
    final r = (2 / 3 * down) / edgeMercator;
    final (rq, rr) = _round(q, r);
    return _idOf(rq, rr);
  }

  /// 칸의 가운데 좌표. 칸 번호가 아니면 [FormatException]을 던진다.
  ({double latitude, double longitude}) centerOf(String cellId) {
    final (q, r) = _parse(cellId);
    final x = edgeMercator * _sqrt3 * (q + r / 2);
    final y = -edgeMercator * 1.5 * r;
    return _unproject(x, y);
  }

  /// 칸 [cellId]에서 [offset]만큼 떨어진 칸의 번호.
  String neighborOf(String cellId, HexOffset offset) {
    final (q, r) = _parse(cellId);
    return _idOf(q + offset.q, r + offset.r);
  }

  /// 칸 [from]에서 본 칸 [to]의 자리.
  HexOffset offsetBetween(String from, String to) {
    final (q1, r1) = _parse(from);
    final (q2, r2) = _parse(to);
    return HexOffset(q2 - q1, r2 - r1);
  }

  /// 칸 번호에서 축 좌표를 꺼낸다.
  (int, int) _parse(String cellId) {
    final parts = cellId.split('_');
    if (parts.length != 3 || parts[0] != version) {
      throw FormatException('칸 번호가 아니다', cellId);
    }
    final q = int.tryParse(parts[1]);
    final r = int.tryParse(parts[2]);
    if (q == null || r == null) throw FormatException('칸 번호가 아니다', cellId);
    return (q, r);
  }

  static String _idOf(int q, int r) => '${version}_${q}_$r';

  /// 위경도를 웹 메르카토르 좌표(미터)로 바꾼다. x는 동쪽, y는 북쪽이 +다.
  static (double, double) _project(double latitude, double longitude) {
    final lat = latitude * math.pi / 180;
    final x = _earthRadius * longitude * math.pi / 180;
    final y = _earthRadius * math.log(math.tan(math.pi / 4 + lat / 2));
    return (x, y);
  }

  /// 웹 메르카토르 좌표를 위경도로 되돌린다.
  static ({double latitude, double longitude}) _unproject(double x, double y) {
    final lat = 2 * math.atan(math.exp(y / _earthRadius)) - math.pi / 2;
    return (
      latitude: lat * 180 / math.pi,
      longitude: x / _earthRadius * 180 / math.pi,
    );
  }

  /// 소수 축 좌표를 가장 가까운 칸으로 반올림한다(정육각 격자의 큐브 반올림).
  static (int, int) _round(double q, double r) {
    final s = -q - r;
    var rq = q.round();
    var rr = r.round();
    final rs = s.round();
    final dq = (rq - q).abs();
    final dr = (rr - r).abs();
    final ds = (rs - s).abs();
    if (dq > dr && dq > ds) {
      rq = -rr - rs;
    } else if (dr > ds) {
      rr = -rq - rs;
    }
    return (rq, rr);
  }
}
