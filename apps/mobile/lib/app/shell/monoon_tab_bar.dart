import 'package:flutter/material.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';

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

/// 탭 네 개 사이에 셔터가 놓인 하단 바.
class MonoonTabBar extends StatelessWidget {
  const MonoonTabBar({
    super.key,
    required this.current,
    required this.onSelected,
    required this.onShutter,
  });

  final MonoonTab current;
  final ValueChanged<MonoonTab> onSelected;
  final VoidCallback onShutter;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget item(MonoonTab tab) {
      final selected = tab == current;
      final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;
      return Expanded(
        // 하위 요소의 접근성 정보를 빼고 이름을 하나로 읽히게 하므로,
        // 화면 낭독이 실행할 탭 동작을 여기에 직접 연결해야 한다.
        child: Semantics(
          selected: selected,
          button: true,
          label: tab.label,
          excludeSemantics: true,
          onTap: () => onSelected(tab),
          child: InkResponse(
            onTap: () => onSelected(tab),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MonoonIcon(tab.icon, color: color, size: 24),
                const SizedBox(height: 2),
                Text(tab.label, style: TextStyle(color: color, fontSize: 11)),
              ],
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              item(MonoonTab.map),
              item(MonoonTab.neighbors),
              Expanded(
                child: Center(child: ShutterButton(onTap: onShutter)),
              ),
              item(MonoonTab.alerts),
              item(MonoonTab.me),
            ],
          ),
        ),
      ),
    );
  }
}

/// 흰 바탕에 강조 색 테두리만 두른 셔터.
class ShutterButton extends StatelessWidget {
  const ShutterButton({super.key, required this.onTap, this.size = 52});

  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = MonoonColors.of(context).accent;
    final ink = Theme.of(context).colorScheme.onSurface;

    return Semantics(
      button: true,
      label: '영상 찍기',
      child: GestureDetector(
        onTap: onTap,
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
    );
  }
}
