import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/features/viewing/viewmodels/like_controller.dart';

import '../../../support/test_app.dart';

void main() {
  group('좋아요', () {
    test('누르면 한 개 늘고, 다시 누르면 원래대로 돌아온다', () {
      final likes = LikeController();
      addTearDown(likes.dispose);
      final video = testVideo('영상', likes: 7);

      expect(likes.isLiked(video), isFalse);
      expect(likes.likesOf(video), 7);

      likes.toggle(video);
      expect(likes.isLiked(video), isTrue);
      expect(likes.likesOf(video), 8);

      likes.toggle(video);
      expect(likes.isLiked(video), isFalse);
      expect(likes.likesOf(video), 7);
    });

    test('한 영상의 좋아요는 다른 영상에 영향을 주지 않는다', () {
      final likes = LikeController();
      addTearDown(likes.dispose);
      final a = testVideo('가', likes: 1);
      final b = testVideo('나', likes: 1);

      likes.toggle(a);

      expect(likes.likesOf(a), 2);
      expect(likes.likesOf(b), 1);
    });

    test('바뀔 때마다 듣는 쪽에 알린다', () {
      final likes = LikeController();
      addTearDown(likes.dispose);
      var notified = 0;
      likes.addListener(() => notified++);

      final video = testVideo('영상');
      likes.toggle(video);
      likes.toggle(video);

      expect(notified, 2);
    });
  });
}
