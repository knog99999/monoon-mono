import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/designsystem/widgets/glass_surface.dart';
import 'package:monoon/designsystem/widgets/liquid_lens.dart';
import 'package:monoon/designsystem/widgets/monoon_avatar.dart';

/// 하단 탭. 순서가 화면 순서이자 `IndexedStack`의 순서다.
enum MonoonTab {
  map('지도', MonoonIcons.map),
  neighbors('이웃', MonoonIcons.group),
  alerts('알림', MonoonIcons.bell),
  me('나', MonoonIcons.user);

  const MonoonTab(this.label, this.icon);

  final String label;
  final MonoonIcons icon;
}

/// 화면 아래에 떠 있는 유리 바. 탭 네 개 사이에 셔터가 놓인다.
///
/// 고른 탭 뒤에는 진한 회색 바탕이 하나 깔린다. 다른 탭을 누르거나 바를 끌면
/// 바탕이 유리 렌즈로 부풀어 손가락을 따라 미끄러지고, 멈추면 다시 바탕으로 가라앉는다.
/// 모양의 정본은 `docs/ui-design/screens.md`의 "하단 탭"과
/// `docs/ui-design/principles.md`의 "유리 표면"이다.
class MonoonTabBar extends StatefulWidget {
  const MonoonTabBar({
    super.key,
    required this.current,
    required this.onSelected,
    required this.onShutter,
    this.badges = const {},
  });

  /// 새 소식이 있어 아이콘에 점을 찍을 탭. 지금은 읽지 않은 알림이 있을 때 알림 탭에 쓴다.
  final Set<MonoonTab> badges;

  /// 바의 높이.
  static const double barHeight = 64;

  /// 바와 화면 좌우 끝 사이의 틈.
  static const double sideGap = 16;

  /// 바와 그 위 내용 사이의 틈.
  static const double topGap = 8;

  /// 바와 화면 아래 끝 사이의 가장 작은 틈.
  static const double minBottomGap = 12;

  /// 바와 시스템 내비게이션 바 사이의 틈. 안드로이드에서 쓴다.
  static const double systemBarGap = 8;

  /// 바 안쪽의 좌우 여백.
  static const double innerPadding = 6;

  /// 렌즈가 바 위아래로 나오는 길이.
  static const double lensOverhang = 9;

  /// 고른 탭 바탕의 색.
  static const Color selectionColor = Color(0x1F000000);

  final MonoonTab current;
  final ValueChanged<MonoonTab> onSelected;
  final VoidCallback onShutter;

  /// 바와 화면 아래 끝 사이의 틈.
  ///
  /// - iOS: 홈 표시줄은 가는 선이라, 그 영역에 조금 걸치게 띄운다.
  /// - 안드로이드: 시스템 내비게이션 바에는 버튼이 있을 수 있어, 겹치지 않게 그 위에 띄운다.
  static double bottomGapOf(BuildContext context) {
    final systemInset = MediaQuery.viewPaddingOf(context).bottom;
    final gap = Theme.of(context).platform == TargetPlatform.iOS
        ? systemInset - 12
        : systemInset + systemBarGap;
    return gap > minBottomGap ? gap : minBottomGap;
  }

  @override
  State<MonoonTabBar> createState() => _MonoonTabBarState();
}

/// 바는 다섯 칸이고 가운데 칸은 셔터다.
int _slotOf(MonoonTab tab) => switch (tab) {
  MonoonTab.map => 0,
  MonoonTab.neighbors => 1,
  MonoonTab.alerts => 3,
  MonoonTab.me => 4,
};

const _slotCount = 5;

class _MonoonTabBarState extends State<MonoonTabBar>
    with TickerProviderStateMixin {
  /// 바탕의 가로 자리. 칸 단위이고, 0이면 첫 칸의 가운데다.
  late final AnimationController _position;

  /// 0이면 가라앉은 바탕, 1이면 부푼 렌즈다.
  late final AnimationController _lift;

  // 처음 쓸 때 만들면, 한 번도 그리지 않은 채 사라질 때 dispose에서 만들게 되어 실패한다.
  // 칸의 영상으로 바로 들어오면 그 아래의 하단 탭이 그렇게 될 수 있다.
  @override
  void initState() {
    super.initState();
    _position =
        AnimationController.unbounded(
            vsync: this,
            value: _slotOf(widget.current).toDouble(),
          )
          ..addListener(_onPositionTick)
          ..addStatusListener(_onPositionStatus);
    _lift = AnimationController.unbounded(vsync: this);
    _target = _slotOf(widget.current).toDouble();
  }

  /// 관성으로 목표를 살짝 지나쳤다가 돌아온다.
  static const _slide = SpringDescription(mass: 1, stiffness: 240, damping: 19);

  /// 끄는 동안에는 손가락을 놓치지 않게 더 바짝 따라간다.
  static const _follow = SpringDescription(
    mass: 1,
    stiffness: 700,
    damping: 42,
  );

  static const _swell = SpringDescription(mass: 1, stiffness: 380, damping: 30);

  /// 렌즈가 회색 바탕으로 가라앉을 때. 튀지 않고 빠르게 가라앉는다.
  static const _sink = SpringDescription(mass: 1, stiffness: 700, damping: 53);

  /// 목표에서 이만큼(칸 단위) 안에 들어오면 렌즈가 가라앉기 시작한다.
  /// 관성으로 지나쳤다 돌아오는 동안 렌즈가 남아 있지 않게 한다.
  static const _settleDistance = 0.2;

  /// 바탕이 향하는 자리(칸 단위).
  double _target = 0;

  /// 렌즈가 떠 있거나 떠오르는 중인지.
  bool _lifted = false;

  bool _pressed = false;
  bool _dragging = false;

  /// 시스템이 지금 터치를 취소했는지.
  ///
  /// 끄는 도중에 취소되면 Flutter는 끌기가 정상으로 끝난 것처럼 알리므로, 터치 이벤트에서 따로 본다.
  bool _pointerCanceled = false;

  /// 키보드 포커스가 가 있는 탭. 포커스 표시를 그릴 때만 값이 있다.
  MonoonTab? _focusedTab;

  /// 끄는 동안 손가락이 마지막으로 머문 탭. 다른 탭으로 넘어갈 때마다 진동한다.
  MonoonTab? _dragTab;

  /// 끄는 동안 손가락의 자리(칸 단위). 놓을 때 어느 탭인지 이것으로 정한다.
  double? _dragSlot;
  double _slotWidth = 1;
  final _barKey = GlobalKey();

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(MonoonTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current != widget.current && !_dragging) {
      _moveTo(_slotOf(widget.current).toDouble());
    }
  }

  @override
  void dispose() {
    _position.dispose();
    _lift.dispose();
    super.dispose();
  }

  void _moveTo(double slot, {SpringDescription spring = _slide}) {
    if (_reduceMotion) {
      _position.value = slot;
      _lift.value = 0;
      return;
    }
    _target = slot;
    _position.animateWith(
      SpringSimulation(spring, _position.value, slot, _position.velocity),
    );
  }

  void _raise() {
    if (_reduceMotion) return;
    _lifted = true;
    _lift.animateWith(SpringSimulation(_swell, _lift.value, 1, _lift.velocity));
  }

  void _lower() {
    _lifted = false;
    if (_reduceMotion) {
      _lift.value = 0;
      return;
    }
    _lift.animateWith(SpringSimulation(_sink, _lift.value, 0, _lift.velocity));
  }

  bool get _held => _pressed || _dragging;

  /// 손을 뗀 뒤 목표에 거의 닿으면 바로 가라앉는다. 남은 관성은 회색 바탕이 마저 움직인다.
  void _onPositionTick() {
    if (_lifted &&
        !_held &&
        (_position.value - _target).abs() < _settleDistance) {
      _lower();
    }
  }

  void _onPositionStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _lifted && !_held) _lower();
  }

  void _press(MonoonTab tab) {
    HapticFeedback.selectionClick();
    _pressed = true;
    _raise();
    _moveTo(_slotOf(tab).toDouble());
  }

  void _release(MonoonTab tab) {
    _pressed = false;
    widget.onSelected(tab);
    final near = (_position.value - _target).abs() < _settleDistance;
    if (!_position.isAnimating || near) _lower();
  }

  void _cancelPress() {
    _pressed = false;
    if (!_dragging) _moveTo(_slotOf(widget.current).toDouble());
  }

  /// 바 안의 가로 위치를 칸 단위로 바꾼다.
  double _slotAt(double dx) =>
      ((dx - MonoonTabBar.innerPadding) / _slotWidth - 0.5).clamp(
        0.0,
        _slotCount - 1.0,
      );

  /// 칸 단위 위치 [slot]에서 가장 가까운 탭.
  MonoonTab _nearestTab(double slot) => MonoonTab.values.reduce(
    (a, b) => (_slotOf(a) - slot).abs() <= (_slotOf(b) - slot).abs() ? a : b,
  );

  void _dragStart(DragStartDetails details) {
    _dragging = true;
    _raise();
    _followFinger(details.localPosition.dx);
  }

  void _dragUpdate(DragUpdateDetails details) {
    _followFinger(details.localPosition.dx);
  }

  void _followFinger(double dx) {
    final slot = _slotAt(dx);
    final tab = _nearestTab(slot);
    if (_dragTab != null && tab != _dragTab) HapticFeedback.selectionClick();
    _dragTab = tab;
    _dragSlot = slot;
    _moveTo(slot, spring: _follow);
  }

  void _dragEnd(DragEndDetails details) {
    if (_pointerCanceled) {
      _dragCancel();
      return;
    }
    // 바탕은 손가락을 조금 늦게 따라오므로, 놓은 손가락의 자리로 탭을 정한다.
    // 손가락의 자리가 없으면 끌기가 시작되지 않은 것이니 아무것도 고르지 않는다.
    final slot = _dragSlot;
    _stopDragging();
    if (slot == null) {
      _moveTo(_slotOf(widget.current).toDouble());
      return;
    }
    final nearest = _nearestTab(slot);
    _moveTo(_slotOf(nearest).toDouble());
    if (nearest != widget.current) widget.onSelected(nearest);
  }

  /// 시스템이 터치를 취소했다. 아무것도 고르지 않고 원래 탭으로 돌아간다.
  void _dragCancel() {
    _stopDragging();
    _moveTo(_slotOf(widget.current).toDouble());
  }

  void _stopDragging() {
    _dragging = false;
    _dragTab = null;
    _dragSlot = null;
  }

  /// 칸 [slot]의 가운데에 놓인, 너비 [width]와 높이 [height]의 사각형.
  Rect _rectAt(double slot, double width, double height) => Rect.fromCenter(
    center: Offset(
      MonoonTabBar.innerPadding + (slot + 0.5) * _slotWidth,
      MonoonTabBar.barHeight / 2,
    ),
    width: width,
    height: height,
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget item(MonoonTab tab) {
      final selected = tab == widget.current;
      final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;
      final badged = widget.badges.contains(tab);
      return Expanded(
        // 하위 요소의 접근성 정보를 빼고 이름을 하나로 읽히게 하므로,
        // 화면 낭독이 실행할 탭 동작을 여기에 직접 연결해야 한다.
        child: Semantics(
          selected: selected,
          button: true,
          label: badged ? '${tab.label}, 새 소식 있음' : tab.label,
          excludeSemantics: true,
          onTap: () => widget.onSelected(tab),
          // 외장 키보드로 포커스를 옮기고 Enter나 Space로 고를 수 있게 한다.
          child: FocusableActionDetector(
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  widget.onSelected(tab);
                  return null;
                },
              ),
            },
            onShowFocusHighlight: (shown) => setState(() {
              if (shown) {
                _focusedTab = tab;
              } else if (_focusedTab == tab) {
                _focusedTab = null;
              }
            }),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => _press(tab),
              onTapUp: (_) => _release(tab),
              onTapCancel: _cancelPress,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (tab == MonoonTab.me)
                    const MonoonAvatar(size: 26)
                  else
                    _Dotted(
                      dotted: badged,
                      child: MonoonIcon(tab.icon, color: color, size: 24),
                    ),
                  const SizedBox(height: 2),
                  Text(tab.label, style: TextStyle(color: color, fontSize: 11)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        MonoonTabBar.sideGap,
        MonoonTabBar.topGap,
        MonoonTabBar.sideGap,
        MonoonTabBar.bottomGapOf(context),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          _slotWidth =
              (constraints.maxWidth - 2 * MonoonTabBar.innerPadding) /
              _slotCount;

          return Listener(
            onPointerDown: (_) => _pointerCanceled = false,
            onPointerCancel: (_) => _pointerCanceled = true,
            child: GestureDetector(
              onHorizontalDragStart: _dragStart,
              onHorizontalDragUpdate: _dragUpdate,
              onHorizontalDragEnd: _dragEnd,
              onHorizontalDragCancel: _dragCancel,
              child: SizedBox(
                height: MonoonTabBar.barHeight,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_position, _lift]),
                  builder: (context, _) {
                    // 용수철은 목표에 아주 가까워지면 멈추므로, 남은 작은 값은 0으로 본다.
                    final lift = _lift.value < 0.01
                        ? 0.0
                        : _lift.value.clamp(0.0, 1.2);
                    final slot = _position.value;

                    // 빠르게 움직일수록 진행 방향으로 늘어나고 위아래로 눌린다.
                    final speed = (_position.velocity * _slotWidth).abs();
                    final stretch = (speed / 2600).clamp(0.0, 0.28) * lift;

                    final pill = _rectAt(
                      slot,
                      _slotWidth - 4,
                      MonoonTabBar.barHeight - 12,
                    );
                    final lensWidth = _slotWidth * 1.4;
                    final lensHeight =
                        MonoonTabBar.barHeight + 2 * MonoonTabBar.lensOverhang;
                    final lens = _rectAt(
                      slot,
                      (pill.width + (lensWidth - pill.width) * lift) *
                          (1 + stretch),
                      (pill.height + (lensHeight - pill.height) * lift) *
                          (1 - stretch * 0.35),
                    );

                    final barBox =
                        _barKey.currentContext?.findRenderObject()
                            as RenderBox?;
                    final barOrigin = barBox != null && barBox.attached
                        ? barBox.localToGlobal(Offset.zero)
                        : Offset.zero;

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: Transform.scale(
                            // 렌즈가 부풀면 바도 조금 커진다.
                            scale: 1 + 0.03 * lift,
                            child: GlassSurface(
                              key: _barKey,
                              borderRadius: BorderRadius.circular(
                                MonoonTabBar.barHeight / 2,
                              ),
                              child: Stack(
                                children: [
                                  Positioned.fromRect(
                                    rect: pill,
                                    child: Opacity(
                                      key: const ValueKey('tab-selection'),
                                      opacity: (1 - lift).clamp(0.0, 1.0),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: MonoonTabBar.selectionColor,
                                          borderRadius: BorderRadius.circular(
                                            pill.height / 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: MonoonTabBar.innerPadding,
                                    ),
                                    child: Row(
                                      children: [
                                        item(MonoonTab.map),
                                        item(MonoonTab.neighbors),
                                        Expanded(
                                          child: Center(
                                            child: ShutterButton(
                                              onTap: widget.onShutter,
                                            ),
                                          ),
                                        ),
                                        item(MonoonTab.alerts),
                                        item(MonoonTab.me),
                                      ],
                                    ),
                                  ),
                                  if (_focusedTab case final focused?)
                                    Positioned.fromRect(
                                      rect: _rectAt(
                                        _slotOf(focused).toDouble(),
                                        _slotWidth - 2,
                                        MonoonTabBar.barHeight - 10,
                                      ),
                                      child: IgnorePointer(
                                        child: DecoratedBox(
                                          key: const ValueKey('tab-focus'),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              (MonoonTabBar.barHeight - 10) / 2,
                                            ),
                                            border: Border.all(
                                              color: scheme.onSurface,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (lift > 0.02)
                          Positioned.fromRect(
                            rect: lens,
                            child: IgnorePointer(
                              child: LiquidLens(
                                globalOrigin: barOrigin + lens.topLeft,
                                strength: lift.clamp(0.0, 1.0),
                                aberration: 0.8 + stretch * 5,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 흰 바탕에 강조 색 테두리만 두른 셔터.
class ShutterButton extends StatefulWidget {
  const ShutterButton({super.key, required this.onTap, this.size = 52});

  final VoidCallback onTap;
  final double size;

  @override
  State<ShutterButton> createState() => _ShutterButtonState();
}

class _ShutterButtonState extends State<ShutterButton> {
  bool _focused = false;

  void _shoot() {
    HapticFeedback.lightImpact();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final accent = MonoonColors.of(context).accent;
    final ink = Theme.of(context).colorScheme.onSurface;
    final size = widget.size;

    return Semantics(
      button: true,
      label: '영상 찍기',
      // 외장 키보드로 포커스를 옮기고 Enter나 Space로 누를 수 있게 한다.
      child: FocusableActionDetector(
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _shoot();
              return null;
            },
          ),
        },
        onShowFocusHighlight: (shown) => setState(() => _focused = shown),
        child: GestureDetector(
          onTap: _shoot,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: _focused
                  ? Border.all(
                      color: ink,
                      width: 2,
                      strokeAlign: BorderSide.strokeAlignOutside,
                    )
                  : null,
            ),
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: accent, width: 4),
              ),
              child: Container(
                width: size * 0.28,
                height: size * 0.28,
                decoration: BoxDecoration(shape: BoxShape.circle, color: ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 아이콘의 오른쪽 위에 강조 색 점을 찍는다. [dotted]가 거짓이면 아이콘만 그린다.
class _Dotted extends StatelessWidget {
  const _Dotted({required this.dotted, required this.child});

  final bool dotted;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!dotted) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          right: -2,
          top: -1,
          child: Container(
            key: const Key('tab-badge'),
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: MonoonColors.of(context).accent,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
