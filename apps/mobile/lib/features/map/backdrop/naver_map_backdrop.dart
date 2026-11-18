import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:monoon/domain/entities/cell_grid.dart';
import 'package:monoon/features/map/backdrop/map_view.dart';
import 'package:monoon/features/map/widgets/map_backdrop.dart';

/// 네이버 지도 장치. SDK를 준비하고, 준비한 결과에 따라 지도나 단순한 배경을 그린다.
///
/// 앱을 시작할 때 `app/di`가 하나 만들어 [prepare]를 부르고, [backdrop]을
/// 지도 화면에 넘긴다. 화면은 SDK도, 지도를 쓸 수 있는지도 모른다.
///
/// 규칙의 정본은 `docs/architecture/mobile.md`의 "기기 기능"이다.
class NaverMapDevice {
  /// [available]은 테스트에서 준비를 마친 장치를 만들 때만 쓴다.
  NaverMapDevice({@visibleForTesting bool available = false})
    : _available = ValueNotifier(available);

  final ValueNotifier<bool> _available;

  /// 네이버 지도를 쓸 수 있는지. 인증에 실패하면 거짓이 되고 단순한 배경으로 돌아간다.
  ValueListenable<bool> get available => _available;

  /// 네이버 지도 SDK를 준비한다. 앱을 시작할 때 한 번 부른다.
  ///
  /// [clientId]는 네이버 클라우드 콘솔의 Maps 애플리케이션 Client ID다.
  Future<void> prepare(String clientId) async {
    try {
      await FlutterNaverMap().init(
        clientId: clientId,
        onAuthFailed: (error) {
          log('네이버 지도 인증 실패: $error', name: 'monoon');
          _available.value = false;
        },
      );
      _available.value = true;
    } on Exception catch (error) {
      log('네이버 지도 준비 실패: $error', name: 'monoon');
      _available.value = false;
    }
  }

  /// [MapView]에 맞춘 네이버 지도 배경. 지도를 쓸 수 없으면 단순한 배경을 그린다.
  late final MapBackdropBuilder backdrop = MapBackdropBuilder(
    _build,
    showsLogo: true,
  );

  Widget _build(BuildContext context, MapView? view) =>
      ValueListenableBuilder<bool>(
        valueListenable: _available,
        builder: (context, available, _) {
          if (!available || view == null) return const MapBackdrop();
          try {
            const CellGrid().centerOf(view.cellId);
          } on FormatException {
            // 예시 칸처럼 격자의 칸이 아니면 지도에 맞출 수 없다.
            return const MapBackdrop();
          }
          return NaverMapBackdrop(view: view);
        },
      );
}

/// 칸 뒤에 까는 네이버 지도. 움직일 수 없고, 가운데 칸에 맞춰 둔다.
///
/// 규칙의 정본은 `docs/function-spec/map.md`의 "지도 배경"이다.
class NaverMapBackdrop extends StatefulWidget {
  const NaverMapBackdrop({super.key, required this.view});

  final MapView view;

  @override
  State<NaverMapBackdrop> createState() => _NaverMapBackdropState();
}

class _NaverMapBackdropState extends State<NaverMapBackdrop> {
  NaverMapController? _controller;

  NCameraPosition get _camera {
    final center = const CellGrid().centerOf(widget.view.cellId);
    return NCameraPosition(
      target: NLatLng(center.latitude, center.longitude),
      zoom: widget.view.zoom,
    );
  }

  @override
  void didUpdateWidget(NaverMapBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controller = _controller;
    if (controller == null || oldWidget.view == widget.view) return;
    // 내 칸이 바뀌거나 화면 크기가 바뀌면 지도를 다시 맞춘다.
    final camera = _camera;
    unawaited(
      controller.updateCamera(
        NCameraUpdate.withParams(target: camera.target, zoom: camera.zoom),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final padding = view.contentPadding;
    return ExcludeSemantics(
      child: NaverMap(
        options: NaverMapViewOptions(
          initialCameraPosition: _camera,
          contentPadding: padding,
          // 지도는 배경이라 손으로 움직이지 않는다. 칸을 누르는 것은 앱이 받는다.
          scrollGesturesEnable: false,
          zoomGesturesEnable: false,
          rotationGesturesEnable: false,
          tiltGesturesEnable: false,
          stopGesturesEnable: false,
          consumeSymbolTapEvents: false,
          scaleBarEnable: false,
          indoorLevelPickerEnable: false,
          locale: const Locale('ko'),
          // 로고는 가리지 않고 하단 바 바로 위 왼쪽에 둔다.
          // 로고 자리는 지도 안쪽 여백 안에서 잡히므로 아래쪽 여백만큼 덜 띄운다.
          logoAlign: NLogoAlign.leftBottom,
          logoMargin: EdgeInsets.only(
            left: MapView.logoLeft,
            bottom: (view.bottomInset + MapView.logoGap - padding.bottom).clamp(
              0,
              double.infinity,
            ),
          ),
        ),
        onMapReady: (controller) => _controller = controller,
      ),
    );
  }
}
