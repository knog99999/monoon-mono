import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/features/map/screens/map_page.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';

/// 세로 폰 화면에서 지도가 차지하는 크기들. 마지막은 화면이 짧은 폰이다.
const _phones = [
  Size(390, 700),
  Size(375, 587),
  Size(402, 718),
  Size(360, 640),
];

/// 지도 높이가 칸 다섯 줄 반지름보다 짧아 세로 제한이 걸리는 폰. 작은 화면의 폰이 여기에 해당한다.
const _shortPhone = Size(375, 587);

void main() {
  final layout = HexLayout(const Size(390, 700), topInset: mapTopBarInset);

  group('칸의 자리', () {
    test('맞닿은 여섯 칸은 가운데 칸에서 같은 거리에 있다', () {
      final expected = math.sqrt(3) * layout.radius;
      for (final offset in HexOffset.disk(1).where((o) => o.distance == 1)) {
        final distance =
            (layout.centerOf(offset) - layout.centerOf(HexOffset.center))
                .distance;
        expect(distance, closeTo(expected, 0.001), reason: '$offset');
      }
    });

    test('이름 붙인 자리가 실제 방향과 맞는다', () {
      final c = layout.centerOf(HexOffset.center);
      Offset d(HexOffset offset) => layout.centerOf(offset) - c;

      expect(d(HexOffset.west).dx, lessThan(0));
      expect(d(HexOffset.west).dy, closeTo(0, 0.001));
      expect(d(HexOffset.east).dx, greaterThan(0));
      expect(d(HexOffset.northWest).dx, lessThan(0));
      expect(d(HexOffset.northWest).dy, lessThan(0));
      expect(d(HexOffset.northEast).dx, greaterThan(0));
      expect(d(HexOffset.southWest).dy, greaterThan(0));
      expect(d(HexOffset.southEast).dx, greaterThan(0));

      // 바로 위와 바로 아래 칸은 가운데 칸과 가로 위치가 같다.
      expect(d(HexOffset.north).dx, closeTo(0, 0.001));
      expect(d(HexOffset.north).dy, closeTo(-3 * layout.radius, 0.001));
      expect(d(HexOffset.south).dx, closeTo(0, 0.001));
      expect(d(HexOffset.south).dy, closeTo(3 * layout.radius, 0.001));
      expect(d(HexOffset.farNorthWest).dx, lessThan(0));
      expect(d(HexOffset.farNorthEast).dx, greaterThan(0));
      expect(d(HexOffset.farSouthWest).dy, greaterThan(0));
      expect(d(HexOffset.farSouthEast).dx, greaterThan(0));
    });
  });

  group('화면을 칸으로 채우기', () {
    test('세로 폰 화면에는 열세 칸이 보인다', () {
      for (final screen in _phones.where((s) => s != _shortPhone)) {
        final visible = HexLayout(
          screen,
          topInset: mapTopBarInset,
        ).visibleOffsets();
        expect(visible, hasLength(13), reason: '$screen');
      }
    });

    test('화면이 짧은 폰에서는 칸이 조금 작아져 양옆에 바깥 칸이 가늘게 더 보인다', () {
      final short = HexLayout(_shortPhone, topInset: mapTopBarInset);
      final visible = short.visibleOffsets();
      final screen = Offset.zero & _shortPhone;

      expect(visible.toSet(), containsAll(layout.visibleOffsets()));
      for (final extra in visible.toSet().difference(
        layout.visibleOffsets().toSet(),
      )) {
        final shown = short.boundsOf(extra).intersect(screen);
        expect(shown.width, lessThan(12), reason: '$extra');
      }
    });

    test('보이는 열세 칸은 내 칸, 맞닿은 여섯 칸, 위아래 줄의 바깥 여섯 칸이다', () {
      expect(layout.visibleOffsets().toSet(), {
        HexOffset.center,
        HexOffset.northWest,
        HexOffset.northEast,
        HexOffset.west,
        HexOffset.east,
        HexOffset.southWest,
        HexOffset.southEast,
        HexOffset.north,
        HexOffset.farNorthWest,
        HexOffset.farNorthEast,
        HexOffset.south,
        HexOffset.farSouthWest,
        HexOffset.farSouthEast,
      });
    });

    test('화면의 모든 곳이 어느 칸엔가 속한다', () {
      for (final screen in _phones) {
        final phone = HexLayout(screen, topInset: mapTopBarInset);
        for (var x = 1.0; x < screen.width; x += 7) {
          for (var y = 1.0; y < screen.height; y += 7) {
            expect(
              phone.offsetAt(Offset(x, y)),
              isNotNull,
              reason: '$screen 의 ($x, $y)',
            );
          }
        }
      }
    });

    test('먼 칸부터 그려서 내 칸이 맨 위에 온다', () {
      final visible = layout.visibleOffsets();
      expect(visible.last, HexOffset.center);
      for (var i = 1; i < visible.length; i++) {
        expect(visible[i].distance, lessThanOrEqualTo(visible[i - 1].distance));
      }
    });
  });

  group('아래쪽에 떠 있는 바가 있을 때', () {
    const screen = Size(390, 794);
    const barInset = 94.0;

    test('바에 가려지지 않는 영역만 있을 때와 칸의 크기와 자리가 같다', () {
      final behindBar = HexLayout(
        screen,
        topInset: mapTopBarInset,
        bottomInset: barInset,
      );
      final withoutBar = HexLayout(
        Size(screen.width, screen.height - barInset),
        topInset: mapTopBarInset,
      );

      expect(behindBar.radius, withoutBar.radius);
      for (final offset in HexOffset.disk(2)) {
        expect(
          behindBar.centerOf(offset),
          withoutBar.centerOf(offset),
          reason: '$offset',
        );
      }
    });

    test('내 칸은 위쪽 바와 아래쪽 바 사이의 가운데에 온다', () {
      final layout = HexLayout(
        screen,
        topInset: mapTopBarInset,
        bottomInset: barInset,
      );

      expect(
        layout.center.dy,
        closeTo((mapTopBarInset + screen.height - barInset) / 2, 0.001),
      );
    });

    test('칸 이름은 바 뒤에 놓지 않는다', () {
      final layout = HexLayout(
        screen,
        topInset: mapTopBarInset,
        bottomInset: barInset,
      );

      for (final offset in HexOffset.disk(2)) {
        final alignment = layout.labelAlignmentOf(offset);
        if (alignment == null) continue;
        final label = alignment.inscribe(
          const Size(116, 36),
          layout.boundsOf(offset),
        );
        expect(
          label.bottom,
          lessThanOrEqualTo(screen.height - barInset),
          reason: '$offset',
        );
      }
    });

    test('바 뒤로도 칸이 이어져서 더 많은 칸이 화면에 걸친다', () {
      final behindBar = HexLayout(
        screen,
        topInset: mapTopBarInset,
        bottomInset: barInset,
      );
      final withoutBar = HexLayout(
        Size(screen.width, screen.height - barInset),
        topInset: mapTopBarInset,
      );

      expect(
        behindBar.visibleOffsets().toSet(),
        containsAll(withoutBar.visibleOffsets()),
      );
      // 바 뒤의 점도 칸 안에 있다.
      expect(
        behindBar.offsetAt(Offset(screen.width / 2, screen.height - 20)),
        isNotNull,
      );
    });
  });

  group('누른 곳 판정', () {
    test('칸의 중심은 그 칸으로 판정된다', () {
      for (final offset in HexOffset.disk(2)) {
        expect(layout.offsetAt(layout.centerOf(offset)), offset);
      }
    });

    test('가운데 칸의 사각형 모서리는 이웃 칸으로 판정된다', () {
      final center = layout.centerOf(HexOffset.center);
      final northWest = layout.centerOf(HexOffset.northWest);
      // 북서쪽 칸 안쪽이면서 가운데 칸을 감싸는 사각형에도 들어가는 점.
      final point = northWest + (center - northWest) * 0.45;

      expect(layout.boundsOf(HexOffset.center).contains(point), isTrue);
      expect(layout.offsetAt(point), HexOffset.northWest);
    });
  });

  group('칸 이름을 놓을 자리', () {
    test('온전히 보이는 다섯 칸은 아래쪽에 이름을 놓는다', () {
      for (final offset in const [
        HexOffset.center,
        HexOffset.northWest,
        HexOffset.northEast,
        HexOffset.southWest,
        HexOffset.southEast,
      ]) {
        expect(layout.labelAlignmentOf(offset)!.y, greaterThan(0));
      }
    });

    test('바로 위 칸은 아래쪽에, 바로 아래 칸은 위쪽에 이름을 놓는다', () {
      expect(layout.labelAlignmentOf(HexOffset.north)!.y, greaterThan(0));
      expect(layout.labelAlignmentOf(HexOffset.south)!.y, lessThan(0));
    });

    test('옆으로 잘리는 칸은 이름을 놓지 않는다', () {
      for (final offset in const [
        HexOffset.west,
        HexOffset.east,
        HexOffset.farNorthWest,
        HexOffset.farNorthEast,
        HexOffset.farSouthWest,
        HexOffset.farSouthEast,
      ]) {
        expect(layout.labelAlignmentOf(offset), isNull, reason: '$offset');
      }
    });
  });
}
