import 'package:flutter/material.dart';
import 'package:monoon/designsystem/theme/accent.dart';

/// "나" 탭. 지금은 강조 색을 고르는 설정만 있다.
class MePage extends StatelessWidget {
  const MePage({
    super.key,
    required this.accent,
    required this.onAccentChanged,
  });

  final AccentPreset accent;
  final ValueChanged<AccentPreset> onAccentChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        Text('나', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          '프로필과 지난 영상이 보일 자리예요.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 32),
        Text('강조 색', style: theme.textTheme.titleSmall),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final preset in AccentPreset.values)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _AccentSwatch(
                  preset: preset,
                  selected: preset == accent,
                  onTap: () => onAccentChanged(preset),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AccentPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: '강조 색 ${preset.label}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? ink : Colors.transparent,
              width: 2,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: preset.color,
            ),
          ),
        ),
      ),
    );
  }
}
