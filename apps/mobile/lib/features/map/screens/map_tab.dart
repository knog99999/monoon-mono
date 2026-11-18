import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/designsystem/widgets/monoon_wordmark.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/features/map/screens/map_page.dart';
import 'package:monoon/features/map/viewmodels/map_state.dart';
import 'package:monoon/features/map/providers/map_providers.dart';

/// 지도 탭. 위에는 워드마크가 있는 머리 영역, 아래에는 [place]를 가운데 둔 동네가 있다.
///
/// 동네를 받아 오는 동안에는 지도 배경만 보여준다.
/// 규칙의 정본은 `docs/function-spec/map.md`의 "화면 위쪽"이다.
class MapTab extends ConsumerWidget {
  const MapTab({super.key, required this.place});

  final MyPlace place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final neighborhood = ref.watch(neighborhoodProvider(place)).value;
    return Column(
      children: [
        const MapHeader(),
        Expanded(
          child: neighborhood == null
              ? ref.watch(mapBackdropProvider).build(context, null)
              : MapPage(neighborhood: neighborhood),
        ),
      ],
    );
  }
}

/// 지도 탭의 머리 영역. 흰 바탕의 왼쪽 위에 워드마크를 둔다.
class MapHeader extends StatelessWidget {
  const MapHeader({super.key});

  /// 머리 영역의 높이. 지도와 칸은 그 아래부터 채운다.
  static const height = 52.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.only(left: 16),
      alignment: Alignment.centerLeft,
      child: const MonoonWordmark(height: 18),
    );
  }
}
