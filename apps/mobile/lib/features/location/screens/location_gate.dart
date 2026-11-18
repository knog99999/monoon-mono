import 'package:flutter/material.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/domain/failures/locate_failure.dart';
import 'package:monoon/domain/repositories/place_locator.dart';

/// 내 위치를 확인한 뒤에 [builder]가 만든 화면을 보여준다.
///
/// 지도는 내 칸을 가운데 두고, 영상은 내 칸에 올라간다. 그래서 내가 있는 칸을
/// 알기 전에는 앱의 다른 화면을 보여주지 않고, 알 수 없으면 이유와 할 일을 안내한다.
///
/// 규칙의 정본은 `docs/function-spec/map.md`의 "내 칸 정하기"다.
class LocationGate extends StatefulWidget {
  const LocationGate({
    super.key,
    required this.locator,
    required this.onPlaceChanged,
    required this.builder,
  });

  final PlaceLocator locator;

  /// 내가 있는 곳을 처음 알았을 때, 그리고 그 뒤로 달라졌을 때 부른다.
  /// [builder]보다 먼저 부른다.
  final ValueChanged<MyPlace> onPlaceChanged;

  /// 위치를 확인한 뒤에 보여줄 화면을 만든다.
  final WidgetBuilder builder;

  @override
  State<LocationGate> createState() => _LocationGateState();
}

class _LocationGateState extends State<LocationGate>
    with WidgetsBindingObserver {
  MyPlace? _place;
  LocateProblem? _problem;

  /// 위치를 확인하는 중인지. 겹쳐서 확인하지 않게 막는다.
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locate(askPermission: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 다른 앱에 갔다가 돌아오면 다시 확인한다. 그사이에 칸을 옮겼을 수도 있고,
    // 설정에서 위치 권한을 바꾸고 왔을 수도 있다.
    //
    // 이때는 권한을 묻지 않는다. 권한을 묻는 창이 닫힐 때도 앱으로 돌아온 것으로
    // 치기 때문에, 여기서 또 물으면 거절할 때마다 창이 다시 떠서 끝없이 되풀이된다.
    if (state == AppLifecycleState.resumed) _locate(askPermission: false);
  }

  /// 내가 있는 곳을 확인한다.
  ///
  /// [askPermission]은 사용자가 직접 시작한 확인(앱을 열 때, "다시 시도")에서만 참이다.
  /// 그때는 확인하는 동안 찾고 있다고 알린다. 앱으로 돌아와서 하는 확인은 보이던
  /// 화면을 그대로 둔 채 조용히 한다.
  Future<void> _locate({required bool askPermission}) async {
    if (_locating) return;
    _locating = true;
    if (askPermission && _place == null) setState(() => _problem = null);

    try {
      final place = await widget.locator.locate(askPermission: askPermission);
      if (!mounted) return;
      if (place != _place) {
        widget.onPlaceChanged(place);
        setState(() {
          _place = place;
          _problem = null;
        });
      }
    } on LocateException catch (error) {
      if (!mounted) return;
      // 이미 지도를 보고 있었으면 마지막으로 확인한 칸을 그대로 둔다.
      if (_place == null) setState(() => _problem = error.problem);
    } finally {
      _locating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_place != null) return widget.builder(context);

    final problem = _problem;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: problem == null
                ? const _Locating()
                : _ProblemView(
                    problem: problem,
                    onRetry: () => _locate(askPermission: true),
                    onOpenSettings: () => widget.locator.openSettings(problem),
                  ),
          ),
        ),
      ),
    );
  }
}

/// 위치를 확인하는 동안 보여주는 안내.
class _Locating extends StatelessWidget {
  const _Locating();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        const SizedBox(height: 20),
        Text('내가 있는 칸을 찾고 있어요', style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }
}

/// 위치를 어떻게 쓰는지 알리는 말. 문장마다 줄을 바꿔서 낱말 중간에서 끊기지 않게 한다.
const _privacyNote =
    '위치는 칸 단위로만 쓰여요.\n'
    '정확한 위치는 누구에게도 보이지 않아요.';

/// 위치를 알 수 없는 이유와 할 일을 안내한다.
class _ProblemView extends StatelessWidget {
  const _ProblemView({
    required this.problem,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final LocateProblem problem;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 주 버튼은 앱의 다른 화면과 같이 검은 바탕에 강조 색 테두리를 쓴다.
    final primaryStyle = FilledButton.styleFrom(
      backgroundColor: theme.colorScheme.onSurface,
      foregroundColor: theme.colorScheme.surface,
      minimumSize: const Size(200, 48),
      shape: StadiumBorder(
        side: BorderSide(color: MonoonColors.of(context).accent, width: 3),
      ),
    );
    final (title, description, settingsLabel) = switch (problem) {
      LocateProblem.serviceOff => (
        '기기의 위치 서비스가 꺼져 있어요',
        '내 칸을 가운데 두고 동네를 보여드려요.\n'
            '기기 설정에서 위치 서비스를 켜 주세요.',
        '위치 설정 열기',
      ),
      LocateProblem.permissionDenied => (
        '위치를 쓸 수 없어요',
        '내 칸을 알아야 동네를 보여드릴 수 있어요.\n$_privacyNote',
        null,
      ),
      LocateProblem.permissionBlocked => (
        '위치를 쓸 수 없어요',
        '설정에서 위치 권한을 허용해 주세요.\n$_privacyNote',
        '앱 설정 열기',
      ),
      LocateProblem.failed => ('위치를 찾지 못했어요', '잠시 뒤에 다시 시도해 주세요.', null),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MonoonIcon(
          MonoonIcons.pinOff,
          size: 40,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          description,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        if (settingsLabel != null) ...[
          FilledButton(
            onPressed: onOpenSettings,
            style: primaryStyle,
            child: Text(settingsLabel),
          ),
          const SizedBox(height: 4),
          TextButton(onPressed: onRetry, child: const Text('다시 시도')),
        ] else
          FilledButton(
            onPressed: onRetry,
            style: primaryStyle,
            child: const Text('다시 시도'),
          ),
      ],
    );
  }
}
