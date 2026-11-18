import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/domain/entities/map_cell.dart';
import 'package:monoon/features/map/viewmodels/map_state.dart';
import 'package:monoon/features/map/widgets/cell_style.dart';
import 'package:monoon/features/map/widgets/hex_geometry.dart';
import 'package:monoon/features/map/widgets/rising_posts.dart';

/// 칸과 칸 사이에 지도가 보이도록 육각형을 안쪽으로 줄이는 값.
const double _gap = 6;

/// 지도 위에 놓이는 칸 하나.
///
/// 반투명한 타일, 좋아요에 따라 굵어지는 테두리, 칸 이름과 영상 개수,
/// 칸 안에서 떠오르는 글로 이루어진다. 누르는 동작은 지도 화면이 육각형 모양으로 판정한다.
class CellTile extends ConsumerWidget {
  const CellTile({
    super.key,
    required this.cell,
    required this.mine,
    required this.labelAlignment,
    required this.onTap,
    this.seed,
  });

  final MapCell cell;

  /// 내 칸인지.
  final bool mine;

  /// 칸 이름과 영상 개수를 놓을 자리. 화면에서 잘려 보여줄 수 없으면 null이다.
  final Alignment? labelAlignment;

  /// 화면 낭독 사용자가 칸을 열 때 쓴다.
  final VoidCallback onTap;

  final int? seed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final accent = MonoonColors.of(context).accent;
    final heat = cell.heat(likesOf: watchMapLikes(ref).likesOf);
    final border = cellBorder(
      heat: heat,
      mine: mine,
      accent: accent,
      ink: theme.colorScheme.onSurface,
    );

    return Semantics(
      button: true,
      label: '${cell.name} 칸, 영상 ${cell.videoCount}개${mine ? ', 내 칸' : ''}',
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (heat >= hotHeat) _Ripple(color: accent),
          CustomPaint(
            painter: CellShapePainter(border: border, mine: mine),
          ),
          ClipPath(
            clipper: const HexClipper(inset: _gap + 3),
            child: RisingPosts(cell: cell, seed: seed),
          ),
          if (labelAlignment != null)
            ExcludeSemantics(
              child: Align(
                alignment: labelAlignment!,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      mine ? '${cell.name} · 내 칸' : cell.name,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      '영상 ${cell.videoCount}',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 칸의 바탕과 테두리를 그린다.
class CellShapePainter extends CustomPainter {
  const CellShapePainter({required this.border, required this.mine});

  final CellBorder border;

  /// 내 칸인지.
  final bool mine;

  /// 칸 바탕의 흰색 불투명도. 내 칸은 바탕 없이 테두리만 그려 뒤의 지도가 그대로 보인다.
  double get fillOpacity => mine ? 0 : 0.62;

  @override
  void paint(Canvas canvas, Size size) {
    final path = hexPath(size.center(Offset.zero), size.height / 2 - _gap);
    canvas.drawPath(
      path,
      Paint()..color = Colors.white.withValues(alpha: fillOpacity),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = border.width
        ..color = border.color,
    );
  }

  @override
  bool shouldRepaint(CellShapePainter oldDelegate) =>
      oldDelegate.mine != mine ||
      oldDelegate.border.color != border.color ||
      oldDelegate.border.width != border.width;
}

/// 핫한 칸의 테두리가 바깥으로 약하게 퍼지는 물결.
///
/// 기기에서 움직임 줄이기를 켜면 그리지 않는다.
class _Ripple extends StatefulWidget {
  const _Ripple({required this.color});

  final Color color;

  @override
  State<_Ripple> createState() => _RippleState();
}

class _RippleState extends State<_Ripple> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        painter: _RipplePainter(animation: _controller, color: widget.color),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  _RipplePainter({required this.animation, required this.color})
    : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  /// 한 주기 가운데 물결이 퍼지는 구간의 비율. 나머지 시간은 쉰다.
  static const _activePart = 0.4;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t > _activePart) return;
    final progress = t / _activePart;
    final radius = (size.height / 2 - _gap) * (1 + 0.12 * progress);
    canvas.drawPath(
      hexPath(size.center(Offset.zero), radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 1.5
        ..color = color.withValues(alpha: 0.4 * (1 - progress)),
    );
  }

  @override
  bool shouldRepaint(_RipplePainter oldDelegate) => oldDelegate.color != color;
}
