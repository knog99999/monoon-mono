import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monoon/app/router/app_router.dart';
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

  /// 경로 표. 하단 탭은 강조 색이 바뀌면 다시 그린다.
  late final GoRouter _router = buildAppRouter(
    home: (context) => ValueListenableBuilder<AccentPreset>(
      valueListenable: _accent,
      builder: (context, preset, _) => HomeShell(
        accent: preset,
        onAccentChanged: (next) => _accent.value = next,
        place: _place,
      ),
    ),
  );

  @override
  void dispose() {
    _router.dispose();
    _accent.dispose();
    _place.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AccentPreset>(
      valueListenable: _accent,
      builder: (context, preset, _) => MaterialApp.router(
        title: 'monoon',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(preset),
        routerConfig: _router,
        // 위치 확인 가드. 내 칸을 알기 전에는 어떤 경로도 보여주지 않고,
        // 알고 나면 원래 가려던 경로를 그대로 보여준다.
        //
        // 상태바는 흰 화면 위라서 검은 아이콘을 기본으로 쓴다. 영상 보기처럼 어두운
        // 화면은 그 화면이 흰 아이콘으로 덮어쓰고, 닫히면 다시 이 기본으로 돌아온다.
        // 화면마다 정해 두지 않으면 앞 화면이 바꾼 색이 그대로 남는다.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: LocationGate(
            locator: _locator,
            onPlaceChanged: (place) => _place.value = place,
            builder: (context) => child!,
          ),
        ),
      ),
    );
  }
}
