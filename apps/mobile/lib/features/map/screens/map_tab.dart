import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/my_place.dart';
import 'package:monoon/features/map/screens/map_page.dart';
import 'package:monoon/features/map/viewmodels/map_state.dart';
import 'package:monoon/features/map/providers/map_providers.dart';

/// 지도 탭. [place]를 가운데 둔 동네를 받아 와 보여준다.
///
/// 동네를 받아 오는 동안에는 지도 배경만 보여준다.
class MapTab extends ConsumerWidget {
  const MapTab({super.key, required this.place});

  final MyPlace place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final neighborhood = ref.watch(neighborhoodProvider(place)).value;
    if (neighborhood == null) {
      return ref.watch(mapBackdropProvider).build(context, null);
    }
    return MapPage(neighborhood: neighborhood);
  }
}
