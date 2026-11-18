import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monoon/core/navigation/routes.dart';
import 'package:monoon/core/utils/format_age.dart';
import 'package:monoon/domain/entities/neighbor.dart';
import 'package:monoon/domain/entities/video_post.dart';
import 'package:monoon/features/social/viewmodels/social_state.dart';

/// 이웃 탭. 위에는 내가 추가한 이웃, 아래에는 이웃의 최근 24시간 영상을 최신순으로 보여준다.
///
/// 읽는 곳이라 흰 바탕과 검은 글자로 둔다. 위치는 동 이름까지만 보여준다.
/// 규칙의 정본은 `docs/function-spec/social.md`의 "이웃 탭"이다.
class NeighborsTab extends ConsumerWidget {
  const NeighborsTab({super.key, this.now});

  /// 올린 시간을 계산할 기준 시각. 테스트에서 결과를 고정할 때 쓴다.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final neighbors = ref.watch(neighborsProvider).value ?? const [];
    final feed = ref.watch(neighborFeedProvider).value ?? const [];
    final scheme = Theme.of(context).colorScheme;

    if (neighbors.isEmpty) return const _Empty();

    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Text(
              '이웃',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: neighbors.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) =>
                  _NeighborChip(neighbor: neighbors[index]),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Divider(height: 1, color: scheme.outlineVariant),
        ),
        if (feed.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                '이웃이 최근 24시간 동안 올린 영상이 없어요',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ),
          )
        else
          SliverList.builder(
            itemCount: feed.length,
            itemBuilder: (context, index) =>
                _FeedTile(video: feed[index], now: now ?? DateTime.now()),
          ),
      ],
    );
  }
}

/// 이웃이 없을 때의 안내.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '아직 이웃이 없어요',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              '영상 화면에서 올린 사람의 + 버튼을 누르면 이웃으로 추가돼요.\n'
              '이웃의 영상이 여기에 모여요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// 이웃 한 사람. 서로이웃이면 표시를 붙인다.
class _NeighborChip extends StatelessWidget {
  const _NeighborChip({required this.neighbor});

  final Neighbor neighbor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '${neighbor.name}님${neighbor.mutual ? ', 서로이웃' : ''}',
      excludeSemantics: true,
      child: SizedBox(
        width: 60,
        child: Column(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: const Color(0xFFE7E7EB),
              child: Text(
                neighbor.name.characters.first,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              neighbor.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
            if (neighbor.mutual)
              Text(
                '서로이웃',
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}

/// 이웃의 영상 하나. 누르면 그 사람의 영상을 이 영상부터 이어서 본다.
class _FeedTile extends StatelessWidget {
  const _FeedTile({required this.video, required this.now});

  final VideoPost video;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final caption = video.caption.isEmpty ? '설명 없는 영상' : video.caption;

    return InkWell(
      onTap: () =>
          context.push(Routes.person(video.authorId, videoId: video.id)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFE7E7EB),
              child: Text(
                video.author.characters.first,
                style: TextStyle(fontSize: 13, color: scheme.onSurface),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${video.author}님',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${video.areaName} · ${formatAge(video.postedAt, now: now)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
