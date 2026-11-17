import 'package:flutter/material.dart';

import '../features/map/data/sample_neighborhood.dart';
import '../features/map/map_page.dart';
import '../features/me/me_page.dart';
import '../features/placeholder_page.dart';
import '../theme/accent.dart';
import 'monoon_tab_bar.dart';

/// 하단 탭과 가운데 셔터를 가진 앱의 뼈대.
///
/// 탭 구성의 정본은 `docs/ui-design/screens.md`다.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.accent,
    required this.onAccentChanged,
  });

  final AccentPreset accent;
  final ValueChanged<AccentPreset> onAccentChanged;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  MonoonTab _tab = MonoonTab.map;

  void _openCamera() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const Scaffold(
          appBar: _CloseBar(),
          body: PlaceholderPage(
            title: '찍기',
            description: '최대 5초 영상을 찍는 화면이 들어올 자리예요.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tab.index,
          children: [
            // 다른 탭을 보는 동안에는 지도의 움직임을 멈춘다.
            TickerMode(
              enabled: _tab == MonoonTab.map,
              child: const MapPage(neighborhood: sampleNeighborhood),
            ),
            const PlaceholderPage(
              title: '이웃',
              description: '내가 추가한 이웃의 영상이 모일 자리예요.',
            ),
            const PlaceholderPage(
              title: '알림',
              description: '좋아요, 댓글, 이웃 추가 소식이 보일 자리예요.',
            ),
            MePage(
              accent: widget.accent,
              onAccentChanged: widget.onAccentChanged,
            ),
          ],
        ),
      ),
      bottomNavigationBar: MonoonTabBar(
        current: _tab,
        onSelected: (tab) => setState(() => _tab = tab),
        onShutter: _openCamera,
      ),
    );
  }
}

class _CloseBar extends StatelessWidget implements PreferredSizeWidget {
  const _CloseBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: '닫기',
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}
