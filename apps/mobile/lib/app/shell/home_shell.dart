import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/app/shell/monoon_tab_bar.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/features/map/screens/map_tab.dart';
import 'package:monoon/features/me/screens/me_page.dart';
import 'package:monoon/features/notifications/screens/notifications_tab.dart';
import 'package:monoon/features/notifications/viewmodels/notification_state.dart';
import 'package:monoon/features/posting/flows/record_and_post.dart';
import 'package:monoon/features/social/screens/neighbors_tab.dart';

/// 하단 탭과 가운데 셔터를 가진 앱의 뼈대.
///
/// 탭 구성의 정본은 `docs/ui-design/screens.md`다.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({
    super.key,
    required this.accent,
    required this.onAccentChanged,
    required this.place,
  });

  final AccentPreset accent;
  final ValueChanged<AccentPreset> onAccentChanged;

  /// 내가 지금 있는 곳. 지도는 이곳을 가운데 두고, 영상은 찍은 순간의 이곳에 올라간다.
  final ValueListenable<MyPlace?> place;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  MonoonTab _tab = MonoonTab.map;

  /// 영상을 찍어 올린다. 올렸으면 올린 영상이 떠오르는 것을 볼 수 있게 지도로 돌아간다.
  Future<void> _recordAndPost() async {
    final messenger = ScaffoldMessenger.of(context);
    final place = await recordAndPost(context, ref, here: widget.place);
    if (place == null || !mounted) return;

    setState(() => _tab = MonoonTab.map);
    messenger.showSnackBar(
      SnackBar(
        content: Text('${place.cellName} 칸에 올라갔어요'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationCountProvider).value ?? 0;
    return Scaffold(
      // 하단 바가 떠 있으므로 화면을 바 아래까지 펼친다.
      // 이때 바가 차지하는 높이는 화면의 아래쪽 여백으로 전달된다.
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tab.index,
          children: [
            // 다른 탭을 보는 동안에는 지도의 움직임을 멈춘다.
            TickerMode(
              enabled: _tab == MonoonTab.map,
              child: ValueListenableBuilder<MyPlace?>(
                valueListenable: widget.place,
                builder: (context, place, _) => place == null
                    ? const SizedBox.shrink()
                    : MapTab(place: place),
              ),
            ),
            // 지도 말고는 내용이 하단 바에 가려지지 않게 바 위에서 끝낸다.
            const SafeArea(top: false, child: NeighborsTab()),
            SafeArea(
              top: false,
              child: NotificationsTab(active: _tab == MonoonTab.alerts),
            ),
            SafeArea(
              top: false,
              child: MePage(
                accent: widget.accent,
                onAccentChanged: widget.onAccentChanged,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MonoonTabBar(
        current: _tab,
        onSelected: (tab) => setState(() => _tab = tab),
        onShutter: _recordAndPost,
        badges: {if (unread > 0) MonoonTab.alerts},
      ),
    );
  }
}
