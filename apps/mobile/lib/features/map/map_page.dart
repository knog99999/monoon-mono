import 'package:flutter/material.dart';

import '../cell/cell_page.dart';
import 'model/map_cell.dart';
import 'widgets/cell_tile.dart';
import 'widgets/hex_geometry.dart';
import 'widgets/map_backdrop.dart';

const double _topBarMargin = 8;
const double _topBarHeight = 44;

/// 위쪽 바가 차지하는 높이. 칸이 바에 가려지지 않도록 이만큼 아래에서부터 칸을 놓는다.
const double mapTopBarInset = _topBarMargin + _topBarHeight + _topBarMargin;

/// 지도 탭. 내 칸과 주변 여섯 칸을 보여준다.
///
/// 줌은 고정이고 지도를 움직일 수 없다. 규칙의 정본은 `docs/function-spec/map.md`다.
class MapPage extends StatelessWidget {
  const MapPage({super.key, required this.neighborhood, this.seed});

  final Neighborhood neighborhood;

  /// 떠오르는 글의 난수 씨앗. 테스트에서 결과를 고정할 때 쓴다.
  final int? seed;

  void _openCell(BuildContext context, MapCell cell) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CellPage(cell: cell)));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = HexLayout(constraints.biggest, topInset: mapTopBarInset);

        return Stack(
          children: [
            const Positioned.fill(child: MapBackdrop()),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final slot = layout.slotAt(details.localPosition);
                  final cell = neighborhood.cells[slot];
                  if (cell != null) _openCell(context, cell);
                },
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    for (final entry in neighborhood.cells.entries)
                      Positioned.fromRect(
                        rect: layout.boundsOf(entry.key),
                        child: CellTile(
                          cell: entry.value,
                          mine: entry.key == HexSlot.center,
                          showLabels: !entry.key.isSide,
                          onTap: () => _openCell(context, entry.value),
                          seed: seed == null ? null : seed! + entry.key.index,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: _topBarMargin,
              left: 14,
              right: 14,
              height: _topBarHeight,
              child: _TopBar(areaName: neighborhood.areaName),
            ),
          ],
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.areaName});

  final String areaName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.place_outlined, size: 18, color: scheme.onSurface),
          const SizedBox(width: 6),
          Text(
            areaName,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const Spacer(),
          Icon(Icons.schedule, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            '최근 24시간',
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
