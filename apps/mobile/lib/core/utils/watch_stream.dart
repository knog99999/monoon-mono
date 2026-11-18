import 'dart:async';

/// 지켜보기 시작하면 [current]를 가장 먼저 내고, [changes]가 알릴 때마다 다시 낸다.
///
/// 저장소의 `watch` 메서드가 쓴다. 처음 값은 지켜보기 시작한 다음 차례에 도착한다.
/// Dart의 스트림은 지켜보기를 시작하는 그 순간에는 값을 내보내지 않기 때문이다.
/// 지켜보는 쪽마다 따로 만든다. 그만 지켜보면 [changes]에서도 빠진다.
Stream<T> watchWithCurrent<T>(T Function() current, Stream<void> changes) {
  StreamSubscription<void>? subscription;
  late final StreamController<T> controller;
  controller = StreamController<T>(
    sync: true,
    onListen: () {
      controller.add(current());
      subscription = changes.listen((_) => controller.add(current()));
    },
    // 취소가 끝나기를 기다리지 않는다. 기다리게 하면 `first`처럼 값을 받고 바로
    // 그만 지켜보는 쪽이, 안쪽 구독의 취소가 끝날 때까지 값을 받지 못한다.
    onCancel: () {
      subscription?.cancel();
    },
  );
  return controller.stream;
}
