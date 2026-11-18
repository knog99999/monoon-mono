import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/core/utils/format_age.dart';
import 'package:monoon/designsystem/icons/monoon_icon.dart';
import 'package:monoon/designsystem/theme/accent.dart';
import 'package:monoon/domain/entities/comment.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';
import 'package:monoon/features/viewing/viewmodels/viewing_state.dart';

/// [video]의 댓글 창을 아래에서 올려 연다. 닫히면 끝난다.
///
/// 규칙의 정본은 `docs/function-spec/viewing.md`의 "댓글"이다.
Future<void> showCommentsSheet(
  BuildContext context, {
  required VideoPost video,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  ),
  builder: (_) => CommentsSheet(video: video, now: DateTime.now()),
);

/// 댓글 창. 위에는 댓글 목록, 아래에는 입력창이 있다.
///
/// 읽는 곳이라 흰 바탕과 검은 글자로 두고, 강조 색은 누른 좋아요에만 쓴다.
class CommentsSheet extends ConsumerStatefulWidget {
  const CommentsSheet({super.key, required this.video, required this.now});

  final VideoPost video;

  /// 단 시간을 계산할 기준 시각.
  final DateTime now;

  @override
  ConsumerState<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<CommentsSheet> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _canSend => _input.text.trim().isNotEmpty;

  Future<void> _send() async {
    if (!_canSend) return;
    final text = _input.text;
    _input.clear();
    await ref.read(addCommentProvider)(videoId: widget.video.id, text: text);
    if (!mounted) return;
    // 새 댓글은 맨 아래에 붙으므로 끝까지 내린다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _delete(Comment comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('댓글을 지울까요?'),
        content: const Text('지운 댓글은 되돌릴 수 없어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('두기'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('지우기'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(deleteCommentProvider)(comment);
  }

  @override
  Widget build(BuildContext context) {
    final comments =
        ref.watch(commentsProvider(widget.video.id)).value ?? const [];
    final scheme = Theme.of(context).colorScheme;
    final height = MediaQuery.sizeOf(context).height * 0.62;

    return Padding(
      // 키보드가 올라오면 입력창이 그 위에 오도록 창을 밀어 올린다.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                comments.isEmpty ? '댓글' : '댓글 ${comments.length}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Divider(height: 1, color: scheme.outlineVariant),
            Expanded(
              child: comments.isEmpty
                  ? const _Empty()
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: comments.length,
                      itemBuilder: (context, index) => _CommentTile(
                        comment: comments[index],
                        now: widget.now,
                        onLike: () => ref.read(toggleCommentLikeProvider)(
                          comments[index],
                        ),
                        onDelete: () => _delete(comments[index]),
                      ),
                    ),
            ),
            Divider(height: 1, color: scheme.outlineVariant),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.newline,
                        decoration: InputDecoration(
                          hintText: '댓글 달기',
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFFF2F2F4),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '보내기',
                      onPressed: _canSend ? _send : null,
                      color: scheme.onSurface,
                      disabledColor: scheme.onSurfaceVariant.withValues(
                        alpha: 0.4,
                      ),
                      icon: const MonoonIcon(MonoonIcons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 댓글이 없을 때의 안내.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '아직 댓글이 없어요',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            '첫 댓글을 남겨보세요.',
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// 댓글 하나. 왼쪽에 단 사람, 가운데에 글, 오른쪽에 좋아요가 있다.
class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.now,
    required this.onLike,
    required this.onDelete,
  });

  final Comment comment;
  final DateTime now;
  final VoidCallback onLike;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = MonoonColors.of(context).accent;
    final likeColor = comment.likedByMe ? accent : scheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFFE7E7EB),
            child: Text(
              comment.author.characters.first,
              style: TextStyle(fontSize: 13, color: scheme.onSurface),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      comment.author,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formatAge(comment.postedAt, now: now),
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(comment.text, style: const TextStyle(fontSize: 14)),
                if (comment.mine)
                  GestureDetector(
                    onTap: onDelete,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 2),
                      child: Text(
                        '지우기',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: comment.likedByMe ? '댓글 좋아요 취소' : '댓글 좋아요',
            value: '${comment.likes}개',
            excludeSemantics: true,
            onTap: onLike,
            child: GestureDetector(
              onTap: onLike,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 44,
                child: Column(
                  children: [
                    MonoonIcon(
                      comment.likedByMe
                          ? MonoonIcons.heartFill
                          : MonoonIcons.heart,
                      size: 18,
                      color: likeColor,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${comment.likes}',
                      style: TextStyle(fontSize: 11, color: likeColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
