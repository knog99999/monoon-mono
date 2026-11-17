import 'package:flutter/material.dart';

import 'shell/home_shell.dart';
import 'theme/accent.dart';
import 'theme/app_theme.dart';

/// 앱의 최상위 위젯.
///
/// 강조 색은 사용자가 프리셋에서 고르므로, 선택이 바뀌면 테마를 다시 만든다.
class MonoonApp extends StatefulWidget {
  const MonoonApp({super.key});

  @override
  State<MonoonApp> createState() => _MonoonAppState();
}

class _MonoonAppState extends State<MonoonApp> {
  final _accent = ValueNotifier<AccentPreset>(AccentPreset.pink);

  @override
  void dispose() {
    _accent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AccentPreset>(
      valueListenable: _accent,
      builder: (context, preset, _) {
        return MaterialApp(
          title: 'monoon',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(preset),
          home: HomeShell(
            accent: preset,
            onAccentChanged: (next) => _accent.value = next,
          ),
        );
      },
    );
  }
}
