import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/app/di/app_overrides.dart';
import 'package:monoon/data/device/device_place_locator.dart';
import 'package:monoon/features/location/providers/location_providers.dart';
import 'package:monoon/features/posting/providers/posting_providers.dart';
import 'package:monoon/features/viewing/providers/viewing_providers.dart';

import '../../support/fake_overrides.dart';

/// 기능들이 선언한 장치 provider. 새로 선언하면 여기에도 더한다.
final _declared = <ProviderListenable<Object?>>[
  placeLocatorProvider,
  videoRecorderFactoryProvider,
  recordedVideoPreviewProvider,
  videoPlaybackFactoryProvider,
];

void main() {
  test('앱은 기능들이 선언한 장치를 모두 실제 구현에 연결한다', () {
    final container = ProviderContainer(overrides: appOverrides);
    addTearDown(container.dispose);

    for (final provider in _declared) {
      expect(
        () => container.read(provider),
        returnsNormally,
        reason: '$provider',
      );
    }
    expect(container.read(placeLocatorProvider), isA<DevicePlaceLocator>());
  });

  test('연결하지 않은 장치를 쓰면 바로 실패하고 어디서 연결할지 알려준다', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    for (final provider in _declared) {
      expect(
        () => container.read(provider),
        throwsA(predicate((error) => '$error'.contains('app/di에서 연결해야 한다'))),
        reason: '$provider',
      );
    }
  });

  test('테스트용 가짜도 앱과 같은 장치를 모두 바꿔 끼운다', () {
    final container = ProviderContainer(overrides: fakeOverrides());
    addTearDown(container.dispose);

    for (final provider in _declared) {
      expect(
        () => container.read(provider),
        returnsNormally,
        reason: '$provider',
      );
    }
    expect(fakeOverrides(), hasLength(appOverrides.length));
  });
}
