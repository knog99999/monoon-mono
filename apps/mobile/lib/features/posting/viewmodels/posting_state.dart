import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/entities/place_tag.dart';
import 'package:monoon/features/posting/providers/posting_providers.dart';

/// 칸 둘레에서 영상에 붙일 수 있는 명소와 가게. 칸 가운데에서 가까운 것이 앞에 온다.
///
/// 장소 고르는 화면을 닫으면 버리고, 다시 열면 새로 찾는다.
/// 실패해도 저절로 다시 부르지 않는다. 바깥 서비스의 호출 한도를 아끼고,
/// 사용자가 "다시 불러오기"를 눌렀을 때만 다시 부른다.
final nearbyPlacesProvider = FutureProvider.autoDispose
    .family<NearbyPlaces, String>(
      (ref, cellId) => ref.watch(findNearbyPlacesProvider)(cellId),
      retry: (retryCount, error) => null,
    );
