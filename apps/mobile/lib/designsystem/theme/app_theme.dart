import 'package:flutter/material.dart';
import 'package:monoon/designsystem/theme/accent.dart';

const _ink = Color(0xFF111111);
const _muted = Color(0xFF8A8F98);
const _line = Color(0x14000000);

/// 읽는 영역은 흰 바탕과 검은 글자로 두고, 강조 색은 [MonoonColors]로만 전달한다.
ThemeData buildAppTheme(AccentPreset preset) {
  const scheme = ColorScheme.light(
    primary: _ink,
    onPrimary: Colors.white,
    secondary: _ink,
    onSecondary: Colors.white,
    surface: Colors.white,
    onSurface: _ink,
    onSurfaceVariant: _muted,
    outlineVariant: _line,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    splashFactory: NoSplash.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    extensions: [MonoonColors(accent: preset.color)],
  );
}
