import 'package:flutter/material.dart';

/// 사용자가 고를 수 있는 강조 색 프리셋.
///
/// 값의 정본은 `docs/ui-design/principles.md`다. 여기 값을 바꾸면 문서도 함께 바꾼다.
enum AccentPreset {
  pink('핑크', Color(0xFFFF2E93)),
  orange('오렌지', Color(0xFFFF5A1F)),
  violet('바이올렛', Color(0xFF7A3CFF)),
  mint('민트', Color(0xFF00B8A9));

  const AccentPreset(this.label, this.color);

  final String label;
  final Color color;
}

/// 테마에 실어 보내는 모눈 전용 색.
///
/// 강조 색은 면을 채우는 데 쓰지 않고 테두리에 쓴다.
@immutable
class MonoonColors extends ThemeExtension<MonoonColors> {
  const MonoonColors({required this.accent});

  final Color accent;

  static MonoonColors of(BuildContext context) =>
      Theme.of(context).extension<MonoonColors>()!;

  @override
  MonoonColors copyWith({Color? accent}) =>
      MonoonColors(accent: accent ?? this.accent);

  @override
  MonoonColors lerp(MonoonColors? other, double t) {
    if (other == null) return this;
    return MonoonColors(accent: Color.lerp(accent, other.accent, t)!);
  }
}
