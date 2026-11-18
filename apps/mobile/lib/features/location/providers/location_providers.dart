import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monoon/domain/repositories/place_locator.dart';

// 내 칸을 정하는 데 필요한 장치. 실제 장치는 `app/di`가, 테스트에서는 가짜가 연결한다.

/// 내가 있는 칸을 알아낸다.
final placeLocatorProvider = Provider<PlaceLocator>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);
