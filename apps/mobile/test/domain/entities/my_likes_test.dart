import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/domain/entities/my_likes.dart';

import '../../support/test_app.dart';

void main() {
  test('누르면 한 개 늘고, 다시 누르면 원래대로 돌아온다', () {
    final video = testVideo('영상', likes: 7);
    const none = MyLikes();

    expect(none.isLiked(video), isFalse);
    expect(none.likesOf(video), 7);

    final liked = none.toggled(video.id);
    expect(liked.isLiked(video), isTrue);
    expect(liked.likesOf(video), 8);

    final undone = liked.toggled(video.id);
    expect(undone.isLiked(video), isFalse);
    expect(undone.likesOf(video), 7);
  });

  test('한 영상의 좋아요는 다른 영상에 영향을 주지 않는다', () {
    final a = testVideo('가', likes: 1);
    final b = testVideo('나', likes: 1);

    final likes = const MyLikes().toggled(a.id);

    expect(likes.likesOf(a), 2);
    expect(likes.likesOf(b), 1);
  });

  test('누르기 전의 좋아요는 그대로 남는다', () {
    final video = testVideo('영상');
    const before = MyLikes();

    before.toggled(video.id);

    expect(before.isLiked(video), isFalse);
  });

  test('같은 영상을 누른 좋아요는 같은 것으로 본다', () {
    expect(const MyLikes({'a', 'b'}), const MyLikes({'b', 'a'}));
    expect(const MyLikes({'a'}), isNot(const MyLikes({'b'})));
  });
}
