import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/features/posting/providers/posting_providers.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';

/// 영상을 찍는 화면. 다 찍으면 [RecordedVideo]를 가지고 닫힌다.
///
/// - 셔터를 누르면 녹화가 시작되고, 셔터 테두리가 강조 색으로 차오른다.
/// - 5초가 되면 저절로 끝난다. 그 전에 다시 누르면 멈춘다.
/// - 1초가 되기 전에는 멈출 수 없다.
///
/// 규칙의 정본은 `docs/function-spec/posting.md`다.
///
/// 카메라는 [videoRecorderFactoryProvider]가 정한다.
class RecordPage extends ConsumerStatefulWidget {
  const RecordPage({super.key, required this.cellName});

  /// 영상이 올라갈 칸의 이름. 찍은 순간의 칸으로 자동으로 정해진다.
  final String cellName;

  @override
  ConsumerState<RecordPage> createState() => _RecordPageState();
}

enum _Phase { loading, ready, recording, saving, problem }

class _RecordPageState extends ConsumerState<RecordPage>
    with SingleTickerProviderStateMixin {
  late final VideoRecorder _recorder = ref.read(videoRecorderFactoryProvider)();

  /// 녹화한 시간. 꾸밈이 아니라 영상 길이를 재는 시계라서,
  /// 기기에서 움직임 줄이기를 켜도 길이를 그대로 지킨다.
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: maxVideoLength,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_onClockStatus);

  _Phase _phase = _Phase.loading;
  RecorderProblem? _problem;
  bool _tooShort = false;

  Duration get _elapsed => maxVideoLength * _clock.value;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _clock.dispose();
    unawaited(_recorder.dispose());
    super.dispose();
  }

  Future<void> _initialize() async {
    setState(() {
      _phase = _Phase.loading;
      _problem = null;
    });
    await _guard(() async {
      await _recorder.initialize();
      if (mounted) setState(() => _phase = _Phase.ready);
    });
  }

  /// 카메라 동작이 실패하면 찍을 수 없는 이유를 보여주는 상태로 바꾼다.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on RecorderException catch (error) {
      if (!mounted) return;
      _clock.stop();
      setState(() {
        _phase = _Phase.problem;
        _problem = error.problem;
      });
    }
  }

  void _onClockStatus(AnimationStatus status) {
    // 5초를 다 채우면 저절로 끝난다.
    if (status == AnimationStatus.completed) _finish();
  }

  Future<void> _onShutter() async {
    switch (_phase) {
      case _Phase.ready:
        await _start();
      case _Phase.recording:
        if (_elapsed < minVideoLength) {
          setState(() => _tooShort = true);
        } else {
          await _finish();
        }
      case _Phase.loading || _Phase.saving || _Phase.problem:
        break;
    }
  }

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.recording;
      _tooShort = false;
    });
    await _guard(() async {
      await _recorder.start();
      if (mounted) unawaited(_clock.forward(from: 0));
    });
  }

  Future<void> _finish() async {
    if (_phase != _Phase.recording) return;
    _clock.stop();
    final length = _elapsed;
    setState(() => _phase = _Phase.saving);
    await _guard(() async {
      final path = await _recorder.stop();
      // 저장을 기다리는 사이에 이미 닫았으면 여기서 또 닫지 않는다.
      // 닫히는 움직임이 끝나기 전에는 화면이 아직 남아 있어서, 그대로 닫으면
      // 이 화면 아래에 있던 화면이 대신 닫힌다.
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      Navigator.of(context).pop(RecordedVideo(path: path, length: length));
    });
  }

  Future<void> _switchCamera() async {
    if (_phase != _Phase.ready) return;
    setState(() => _phase = _Phase.loading);
    await _guard(() async {
      await _recorder.switchCamera();
      if (mounted) setState(() => _phase = _Phase.ready);
    });
  }

  @override
  Widget build(BuildContext context) {
    final showPreview = _phase != _Phase.loading && _phase != _Phase.problem;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (showPreview) _recorder.buildPreview(context),
            if (_phase == _Phase.problem)
              _ProblemView(problem: _problem!, onRetry: _initialize),
            SafeArea(
              child: Column(
                children: [
                  _TopBar(
                    cellName: widget.cellName,
                    showSwitch:
                        _phase == _Phase.ready && _recorder.canSwitchCamera,
                    onSwitch: _switchCamera,
                  ),
                  const Spacer(),
                  if (_phase != _Phase.problem) ...[
                    AnimatedBuilder(
                      animation: _clock,
                      builder: (context, _) => Text(
                        _statusText(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _RecordShutter(
                      progress: _clock,
                      recording: _phase == _Phase.recording,
                      enabled:
                          _phase == _Phase.ready || _phase == _Phase.recording,
                      onTap: _onShutter,
                    ),
                    const SizedBox(height: 28),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusText() {
    switch (_phase) {
      case _Phase.loading:
        return '카메라를 켜는 중이에요';
      case _Phase.ready:
        return '눌러서 찍기 · 최대 ${maxVideoLength.inSeconds}초';
      case _Phase.recording:
        if (_tooShort && _elapsed < minVideoLength) {
          return '${minVideoLength.inSeconds}초 이상 찍어야 해요';
        }
        final seconds = _elapsed.inMilliseconds / 1000;
        return '${seconds.toStringAsFixed(1)}초 / ${maxVideoLength.inSeconds}초';
      case _Phase.saving:
        return '영상을 저장하는 중이에요';
      case _Phase.problem:
        return '';
    }
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.cellName,
    required this.showSwitch,
    required this.onSwitch,
  });

  final String cellName;
  final bool showSwitch;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
      child: Row(
        children: [
          IconButton(
            icon: const MonoonIcon(MonoonIcons.close),
            color: Colors.white,
            tooltip: '닫기',
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x66000000),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$cellName 칸에 올라가요',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          ),
          // 버튼이 없을 때도 가운데 글자가 한쪽으로 쏠리지 않게 자리를 남긴다.
          SizedBox(
            width: 48,
            child: showSwitch
                ? IconButton(
                    icon: const MonoonIcon(MonoonIcons.cameraSwitch),
                    color: Colors.white,
                    tooltip: '카메라 전환',
                    onPressed: onSwitch,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

/// 찍기 화면의 셔터. 녹화하는 동안 테두리가 강조 색으로 차오른다.
class _RecordShutter extends StatelessWidget {
  const _RecordShutter({
    required this.progress,
    required this.recording,
    required this.enabled,
    required this.onTap,
  });

  final Animation<double> progress;
  final bool recording;
  final bool enabled;
  final VoidCallback onTap;

  static const double _size = 82;

  @override
  Widget build(BuildContext context) {
    final accent = MonoonColors.of(context).accent;

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: recording ? '녹화 멈추기' : '녹화 시작',
      onTap: enabled ? onTap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: _size,
          height: _size,
          child: CustomPaint(
            painter: _ShutterRingPainter(progress: progress, color: accent),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: recording ? 30 : 56,
                height: recording ? 30 : 56,
                decoration: BoxDecoration(
                  color: enabled ? Colors.white : const Color(0x80FFFFFF),
                  borderRadius: BorderRadius.circular(recording ? 8 : 28),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShutterRingPainter extends CustomPainter {
  _ShutterRingPainter({required this.progress, required this.color})
    : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  static const double _stroke = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      ring..color = const Color(0x59FFFFFF),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.value,
      false,
      ring
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ShutterRingPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 영상을 찍을 수 없을 때 이유와 해결 방법을 알려준다.
class _ProblemView extends StatelessWidget {
  const _ProblemView({required this.problem, required this.onRetry});

  final RecorderProblem problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (title, body) = switch (problem) {
      RecorderProblem.permissionDenied => (
        '카메라와 마이크를 쓸 수 없어요',
        '기기의 설정에서 monoon에 카메라와 마이크를 허용해 주세요.',
      ),
      RecorderProblem.noCamera => (
        '쓸 수 있는 카메라가 없어요',
        '카메라가 있는 기기에서 영상을 찍을 수 있어요.',
      ),
      RecorderProblem.failed => ('카메라를 켜지 못했어요', '잠시 뒤에 다시 시도해 주세요.'),
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xA6FFFFFF), fontSize: 13),
            ),
            if (problem != RecorderProblem.noCamera) ...[
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0x99FFFFFF)),
                ),
                child: const Text('다시 시도'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
