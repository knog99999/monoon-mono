import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monoon/core/navigation/routes.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/features/map/widgets/cell_tile.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';
import 'package:monoon/features/map/widgets/logo_hole_clipper.dart';
import 'package:monoon/features/map/backdrop/map_view.dart';
import 'package:monoon/features/map/providers/map_providers.dart';

/// 지도 탭. 내 칸을 가운데 두고 화면을 칸으로 채운다.
///
/// 줌은 고정이고 지도를 움직일 수 없다. 칸 뒤의 지도는 가운데 칸에 맞춰 깐다.
/// 규칙의 정본은 `docs/function-spec/map.md`다.
class MapPage extends ConsumerWidget {
  const MapPage({super.key, required this.neighborhood, this.seed});

  final Neighborhood neighborhood;

  /// 떠오르는 글의 난수 씨앗. 테스트에서 결과를 고정할 때 쓴다.
  final int? seed;

  /// 칸을 누르면 목록을 거치지 않고 그 칸의 영상을 바로 재생한다.
  void _openCell(BuildContext context, MapCell cell) =>
      context.push(Routes.cell(cell.id));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backdrop = ref.watch(mapBackdropProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        // 하단 바가 떠 있으면 지도는 바 아래까지 이어진다.
        // 바가 가리는 높이는 화면의 아래쪽 여백으로 전달받는다.
        final layout = HexLayout(
          constraints.biggest,
          bottomInset: MediaQuery.paddingOf(context).bottom,
        );
        final visible = layout.visibleOffsets();
        final view = switch (neighborhood.cells[HexOffset.center]) {
          final mine? => MapView(
            cellId: mine.id,
            size: constraints.biggest,
            cellCenter: layout.center,
            cellRadius: layout.radius,
            bottomInset: MediaQuery.paddingOf(context).bottom,
          ),
          null => null,
        };
        Widget cells(Widget child) => backdrop.showsLogo && view != null
            // 지도 로고는 가리지 않는다. 그 자리에는 칸도 떠오르는 글도 그리지 않는다.
            ? ClipPath(clipper: LogoHoleClipper(view.logoArea), child: child)
            : child;

        return Stack(
          children: [
            Positioned.fill(child: backdrop.build(context, view)),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final offset = layout.offsetAt(details.localPosition);
                  final cell = neighborhood.cells[offset];
                  if (cell != null) _openCell(context, cell);
                },
                child: cells(
                  Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      // 화면에 걸치는 칸만 그린다. 먼 칸부터 그려서 내 칸이 맨 위에 온다.
                      for (final (index, offset) in visible.indexed)
                        if (neighborhood.cells[offset] case final cell?)
                          Positioned.fromRect(
                            rect: layout.boundsOf(offset),
                            child: CellTile(
                              cell: cell,
                              mine: offset == HexOffset.center,
                              labelAlignment: layout.labelAlignmentOf(offset),
                              onTap: () => _openCell(context, cell),
                              seed: seed == null ? null : seed! + index,
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
