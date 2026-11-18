import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_like_repository.dart';
import 'package:monoon/domain/entities/my_likes.dart';

import '../../support/test_app.dart';

void main() {
  test('지켜보기 시작하면 지금 좋아요를 먼저 낸다', () async {
    final repository = SampleLikeRepository();
    final seen = <MyLikes>[];

    final subscription = repository.watch().listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    expect(seen, [const MyLikes()]);
  });

  test('누르거나 취소할 때마다 지켜보는 쪽에 바뀐 좋아요를 낸다', () async {
    final repository = SampleLikeRepository();
    final video = testVideo('영상', likes: 7);
    final seen = <MyLikes>[];
    final subscription = repository.watch().listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    await repository.toggle(video.id);
    await repository.toggle(video.id);

    expect(seen.map((likes) => likes.likesOf(video)), [7, 8, 7]);
  });

  test('지켜보는 쪽이 여럿이어도 모두 같은 좋아요를 본다', () async {
    final repository = SampleLikeRepository();
    final video = testVideo('영상');
    final map = <MyLikes>[];
    final viewer = <MyLikes>[];
    final a = repository.watch().listen(map.add);
    final b = repository.watch().listen(viewer.add);
    addTearDown(a.cancel);
    addTearDown(b.cancel);
    await pumpEventQueue();

    await repository.toggle(video.id);

    expect(map.last.isLiked(video), isTrue);
    expect(viewer.last.isLiked(video), isTrue);
  });
}
