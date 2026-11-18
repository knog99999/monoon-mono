import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/widgets/glass_surface.dart';
import 'package:monoon/domain/entities/hex_offset.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/domain/entities/my_likes.dart';
import 'package:monoon/features/map/providers/map_providers.dart';
import 'package:monoon/features/map/viewmodels/map_state.dart';
import 'package:monoon/features/map/widgets/cell_tile.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';
import 'package:monoon/features/map/widgets/map_backdrop.dart';
import 'package:monoon/features/viewing/screens/video_viewer_page.dart';

const double _topBarMargin = 8;
const double _topBarHeight = 44;

/// 위쪽 바가 차지하는 높이. 칸이 바에 가려지지 않도록 이만큼 아래에서부터 칸을 놓는다.
const double mapTopBarInset = _topBarMargin + _topBarHeight + _topBarMargin;

/// 지도 탭. 내 칸을 가운데 두고 화면을 칸으로 채운다.
///
/// 줌은 고정이고 지도를 움직일 수 없다. 규칙의 정본은 `docs/function-spec/map.md`다.
class MapPage extends ConsumerWidget {
  const MapPage({super.key, required this.neighborhood, this.seed});

  final Neighborhood neighborhood;

  /// 떠오르는 글의 난수 씨앗. 테스트에서 결과를 고정할 때 쓴다.
  final int? seed;

  /// 칸을 누르면 목록을 거치지 않고 그 칸의 영상을 바로 재생한다.
  void _openCell(BuildContext context, WidgetRef ref, MapCell cell) {
    final stories = ref.read(openCellProvider)(
      cell: cell,
      neighborhood: neighborhood,
      likes: ref.read(mapLikesProvider).value ?? const MyLikes(),
      now: DateTime.now(),
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VideoViewerPage(
          cellId: cell.id,
          cellName: cell.name,
          videoCount: cell.videoCount,
          stories: stories,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 하단 바가 떠 있으면 지도는 바 아래까지 이어진다.
        // 바가 가리는 높이는 화면의 아래쪽 여백으로 전달받는다.
        final layout = HexLayout(
          constraints.biggest,
          topInset: mapTopBarInset,
          bottomInset: MediaQuery.paddingOf(context).bottom,
        );
        final visible = layout.visibleOffsets();

        return Stack(
          children: [
            const Positioned.fill(child: MapBackdrop()),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final offset = layout.offsetAt(details.localPosition);
                  final cell = neighborhood.cells[offset];
                  if (cell != null) _openCell(context, ref, cell);
                },
                child: Stack(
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
                            onTap: () => _openCell(context, ref, cell),
                            seed: seed == null ? null : seed! + index,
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
    return GlassSurface(
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            MonoonIcon(MonoonIcons.pin, size: 18, color: scheme.onSurface),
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
            MonoonIcon(
              MonoonIcons.time,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              '최근 24시간',
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
