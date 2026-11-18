import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/app/shell/home_shell.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/designsystem/theme/app_theme.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/repositories/place_locator.dart';
import 'package:monoon/features/location/providers/location_providers.dart';
import 'package:monoon/features/location/screens/location_gate.dart';

/// 앱의 최상위 위젯.
///
/// 강조 색은 사용자가 프리셋에서 고르므로, 선택이 바뀌면 테마를 다시 만든다.
/// 장치와 저장소는 위쪽의 `ProviderScope`가 정한다(`app/di`).
class MonoonApp extends ConsumerStatefulWidget {
  const MonoonApp({super.key});

  @override
  ConsumerState<MonoonApp> createState() => _MonoonAppState();
}

class _MonoonAppState extends ConsumerState<MonoonApp> {
  final _accent = ValueNotifier<AccentPreset>(AccentPreset.pink);
  late final PlaceLocator _locator = ref.read(placeLocatorProvider);

  /// 내가 지금 있는 곳. 처음 위치를 알기 전에는 비어 있다.
  ///
  /// 지도와 찍기 화면이 이 값을 따라간다. 동네의 영상과 좋아요는 저장소가 들고 있다.
  final _place = ValueNotifier<MyPlace?>(null);

  @override
  void dispose() {
    _accent.dispose();
    _place.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AccentPreset>(
      valueListenable: _accent,
      builder: (context, preset, _) => MaterialApp(
        title: 'monoon',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(preset),
        home: LocationGate(
          locator: _locator,
          onPlaceChanged: (place) => _place.value = place,
          builder: (context) => HomeShell(
            accent: preset,
            onAccentChanged: (next) => _accent.value = next,
            place: _place,
          ),
        ),
      ),
    );
  }
}
