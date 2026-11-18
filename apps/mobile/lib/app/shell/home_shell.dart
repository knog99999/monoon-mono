import 'package:flutter/material.dart';
import 'package:monoon/app/shell/monoon_tab_bar.dart';
import 'package:monoon/app/shell/placeholder_page.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/features/map/screens/map_page.dart';
import 'package:monoon/features/map/viewmodels/neighborhood_store.dart';
import 'package:monoon/features/me/screens/me_page.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/posting/screens/compose_page.dart';
import 'package:monoon/features/posting/screens/record_page.dart';
import 'package:monoon/features/posting/widgets/recorded_video_preview.dart';

/// 하단 탭과 가운데 셔터를 가진 앱의 뼈대.
///
/// 탭 구성의 정본은 `docs/ui-design/screens.md`다.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.accent,
    required this.onAccentChanged,
    required this.store,
    required this.recorderFactory,
    this.previewBuilder,
  });

  final AccentPreset accent;
  final ValueChanged<AccentPreset> onAccentChanged;

  /// 지도에 보여줄 동네. 영상을 올리면 여기에 더해진다.
  final NeighborhoodStore store;

  /// 영상을 찍을 장치를 만든다.
  final VideoRecorderFactory recorderFactory;

  /// 찍은 영상을 미리 보여줄 위젯. 주지 않으면 영상을 반복 재생한다.
  final RecordedVideoPreviewBuilder? previewBuilder;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  MonoonTab _tab = MonoonTab.map;

  /// 영상을 찍고, 설명을 쓰고, 찍은 칸에 올린다.
  ///
  /// 설명을 쓰는 화면에서 뒤로 가면 다시 찍는다. 찍는 화면을 닫으면 그만둔다.
  Future<void> _recordAndPost() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final store = widget.store;
    final recorderFactory = widget.recorderFactory;
    final previewBuilder = widget.previewBuilder;

    while (true) {
      final video = await navigator.push<RecordedVideo>(
        MaterialPageRoute(
          fullscreenDialog: true,
          // 찍기 전에 내 칸이 바뀌면 올라갈 칸 이름도 따라 바뀐다.
          builder: (_) => ListenableBuilder(
            listenable: store,
            builder: (context, _) => RecordPage(
              recorderFactory: recorderFactory,
              cellName: store.myCell.name,
            ),
          ),
        ),
      );
      if (video == null) return;

      // 찍은 순간에 있던 곳. 설명을 쓰는 동안 다른 칸으로 옮겨도 여기에 올라간다.
      final place = store.myPlace;
      final cellName = place.cellName;

      final caption = await navigator.push<String>(
        MaterialPageRoute(
          builder: (_) => ComposePage(
            video: video,
            cellName: cellName,
            previewBuilder: previewBuilder,
          ),
        ),
      );
      if (caption == null) continue;

      store.addMyVideo(
        place: place,
        filePath: video.path,
        length: video.length,
        caption: caption,
      );
      if (!mounted) return;
      // 올린 영상이 내 칸에서 떠오르는 것을 볼 수 있게 지도로 돌아간다.
      setState(() => _tab = MonoonTab.map);
      messenger.showSnackBar(
        SnackBar(
          content: Text('$cellName 칸에 올라갔어요'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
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
              child: ListenableBuilder(
                listenable: widget.store,
                builder: (context, _) =>
                    MapPage(neighborhood: widget.store.neighborhood),
              ),
            ),
            // 지도 말고는 내용이 하단 바에 가려지지 않게 바 위에서 끝낸다.
            const SafeArea(
              top: false,
              child: PlaceholderPage(
                title: '이웃',
                description: '내가 추가한 이웃의 영상이 모일 자리예요.',
              ),
            ),
            const SafeArea(
              top: false,
              child: PlaceholderPage(
                title: '알림',
                description: '좋아요, 댓글, 이웃 추가 소식이 보일 자리예요.',
              ),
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
      ),
    );
  }
}
