import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_comment_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/data/sample/sample_notification_repository.dart';
import 'package:monoon/data/sample/sample_reactions.dart';
import 'package:monoon/domain/entities/app_notification.dart';

void main() {
  const delay = Duration(milliseconds: 20);
  late SampleNeighborhoodRepository neighborhood;
  late SampleCommentRepository comments;
  late SampleNotificationRepository notifications;
  late SampleReactions reactions;

  setUp(() {
    neighborhood = SampleNeighborhoodRepository();
    comments = SampleCommentRepository(seed: false);
    notifications = SampleNotificationRepository(seed: false);
    reactions = SampleReactions(
      neighborhood: neighborhood,
      comments: comments,
      notifications: notifications,
      delay: delay,
    )..start();
  });

  tearDown(() => reactions.dispose());

  Future<String> post() async => (await neighborhood.postVideo(
    place: samplePlace,
    filePath: '/mine.mp4',
    length: const Duration(seconds: 3),
    caption: '내 영상',
  )).id;

  Future<int> likesOf(String videoId) async => (await neighborhood.recentBy(
    myAuthorId,
  )).singleWhere((video) => video.id == videoId).likes;

  test('내가 영상을 올리면 잠시 뒤 좋아요가 달리고 좋아요 알림이 온다', () async {
    final videoId = await post();
    await pumpEventQueue();
    expect(await notifications.watch().first, isEmpty);

    await Future<void>.delayed(delay * 1.5);

    expect(await likesOf(videoId), 1);
    final like = (await notifications.watch().first).single;
    expect(
      like,
      isA<LikeNotification>()
          .having((n) => n.videoId, 'videoId', videoId)
          .having((n) => n.videoAuthorId, 'videoAuthorId', myAuthorId)
          .having((n) => n.read, 'read', isFalse),
    );
  });

  test('좋아요 뒤에는 댓글이 달리고 댓글 알림이 온다. 알림의 댓글은 실제로 달린 댓글이다', () async {
    final videoId = await post();
    await Future<void>.delayed(delay * 2.5);

    final comment = (await comments.watch(videoId).first).single;
    expect(comment.mine, isFalse);

    final latest = (await notifications.watch().first).first;
    expect(
      latest,
      isA<CommentNotification>()
          .having((n) => n.videoId, 'videoId', videoId)
          .having((n) => n.actorName, 'actorName', comment.author)
          .having((n) => n.text, 'text', comment.text),
    );
  });

  test('그만두면 아직 오지 않은 반응도 오지 않는다', () async {
    await post();
    await pumpEventQueue();
    reactions.dispose();

    await Future<void>.delayed(delay * 3);

    expect(await notifications.watch().first, isEmpty);
  });
}
