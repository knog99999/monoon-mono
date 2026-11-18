import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/features/posting/recorder/video_recorder.dart';
import 'package:monoon/features/posting/widgets/recorded_video_preview.dart';

/// 설명의 가장 긴 길이. 규칙의 정본은 `docs/function-spec/posting.md`다.
const int maxCaptionLength = 100;

/// 찍은 영상에 설명을 쓰고 올리는 화면.
///
/// 올리면 쓴 설명을 가지고 닫힌다. 설명은 선택이라 빈 글자일 수 있다.
/// 뒤로 가면 아무것도 가지지 않고 닫히고, 다시 찍게 된다.
class ComposePage extends StatefulWidget {
  const ComposePage({
    super.key,
    required this.video,
    required this.cellName,
    this.previewBuilder,
  });

  final RecordedVideo video;

  /// 영상이 올라갈 칸의 이름. 찍은 순간의 칸으로 자동으로 정해져 바꿀 수 없다.
  final String cellName;

  /// 찍은 영상을 보여줄 위젯. 주지 않으면 영상을 반복 재생한다.
  final RecordedVideoPreviewBuilder? previewBuilder;

  @override
  State<ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends State<ComposePage> {
  final _caption = TextEditingController();

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _post() => Navigator.of(context).pop(_caption.text.trim());

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = MonoonColors.of(context).accent;
    final seconds = widget.video.length.inMilliseconds / 1000;
    final preview =
        widget.previewBuilder?.call(context, widget.video) ??
        RecordedVideoPreview(video: widget.video);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const MonoonIcon(MonoonIcons.chevronLeft, size: 30),
          tooltip: '다시 찍기',
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: const Text(
          '새 영상',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 104,
                height: 168,
                clipBehavior: Clip.antiAlias,
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent, width: 2.5),
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeSemantics(child: preview),
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x73000000),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${seconds.toStringAsFixed(1)}초',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 168,
                  child: TextField(
                    controller: _caption,
                    maxLength: maxCaptionLength,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(fontSize: 14, height: 1.45),
                    decoration: InputDecoration(
                      hintText: '어떤 순간인가요? (선택)',
                      filled: true,
                      fillColor: const Color(0xFFF5F6F7),
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    buildCounter:
                        (
                          context, {
                          required currentLength,
                          required isFocused,
                          required maxLength,
                        }) => Text(
                          '$currentLength / $maxLength',
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _InfoRow(
            icon: MonoonIcons.hexagon,
            text: '${widget.cellName} 칸',
            trailing: '찍은 위치로 자동',
            trailingIcon: MonoonIcons.lock,
          ),
          const _InfoRow(icon: MonoonIcons.time, text: '지도에 24시간 동안 보여요'),
          const SizedBox(height: 10),
          Text(
            '24시간이 지나면 지도에서 내려가고 내 프로필에 남아요. '
            '정확한 위치는 공개되지 않고 칸 단위로만 보여요.',
            style: TextStyle(
              fontSize: 11,
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          // 키보드가 올라오면 버튼도 함께 올린다.
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            12 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _post,
              style: FilledButton.styleFrom(
                backgroundColor: scheme.onSurface,
                foregroundColor: scheme.surface,
                shape: StadiumBorder(side: BorderSide(color: accent, width: 3)),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('올리기'),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.text,
    this.trailing,
    this.trailingIcon,
  });

  final MonoonIcons icon;
  final String text;
  final String? trailing;
  final MonoonIcons? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: MergeSemantics(
        child: Row(
          children: [
            MonoonIcon(icon, size: 18, color: const Color(0xFF555555)),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
            if (trailing != null)
              Text(
                trailing!,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 6),
              MonoonIcon(
                trailingIcon!,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
