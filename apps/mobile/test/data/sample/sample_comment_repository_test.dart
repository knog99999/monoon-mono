import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_comment_repository.dart';
import 'package:monoon/data/sample/sample_neighborhood.dart';
import 'package:monoon/data/sample/sample_neighborhood_repository.dart';
import 'package:monoon/domain/entities/comment.dart';
import 'package:monoon/domain/entities/hex_offset.dart';

import '../../support/test_app.dart';

/// [videoId] 영상의 지금 댓글.
Future<List<Comment>> _comments(
  SampleCommentRepository repository,
  String videoId,
) => repository.watch(videoId).first;

void main() {
  test('예시 영상 몇 개에는 처음부터 댓글이 달려 있다', () async {
    final repository = SampleCommentRepository(now: testNow);
    final cat = sampleNeighborhood.cells[HexOffset.center]!.posts.firstWhere(
      (post) => post.caption == '편의점 앞 고양이 또 왔어요',
    );

    final comments = await _comments(repository, cat.id);

    expect(comments.map((c) => c.author), ['결', '수']);
    expect(comments.every((c) => !c.mine), isTrue);
  });

  test('예시 댓글 없이 시작할 수 있다', () async {
    final repository = SampleCommentRepository(seed: false);

    expect(await _comments(repository, 'any'), isEmpty);
  });

  test('먼저 단 댓글이 앞에, 새 댓글이 뒤에 온다', () async {
    final repository = SampleCommentRepository(seed: false);

    await repository.add(videoId: 'v', text: '두 번째', now: testNow);
    await repository.add(
      videoId: 'v',
      text: '첫 번째',
      now: testNow.subtract(const Duration(minutes: 1)),
    );

    expect((await _comments(repository, 'v')).map((c) => c.text), [
      '첫 번째',
      '두 번째',
    ]);
  });

  test('내가 단 댓글에는 내 정보가 들어가고 내 것으로 표시된다', () async {
    final repository = SampleCommentRepository(seed: false);

    final comment = await repository.add(
      videoId: 'v',
      text: '안녕하세요',
      now: testNow,
    );

    expect(comment.authorId, myAuthorId);
    expect(comment.author, myAuthorName);
    expect(comment.mine, isTrue);
    expect(comment.likes, 0);
    expect(comment.postedAt, testNow);
  });

  test('댓글은 영상마다 따로 쌓인다', () async {
    final repository = SampleCommentRepository(seed: false);

    await repository.add(videoId: 'a', text: '가');
    await repository.add(videoId: 'b', text: '나');

    expect((await _comments(repository, 'a')).map((c) => c.text), ['가']);
    expect((await _comments(repository, 'b')).map((c) => c.text), ['나']);
  });

  test('댓글이 바뀔 때마다 지켜보는 쪽에 새 목록을 낸다', () async {
    final repository = SampleCommentRepository(seed: false);
    final seen = <List<Comment>>[];
    final subscription = repository.watch('v').listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    final comment = await repository.add(videoId: 'v', text: '가');
    await repository.toggleLike(comment.id);
    await repository.delete(comment.id);

    expect(seen.map((list) => list.length), [0, 1, 1, 0]);
    expect(seen[2].single.likes, 1);
  });

  test('댓글 좋아요를 누르면 하나 늘고 내가 누른 것으로 표시되며, 다시 누르면 돌아온다', () async {
    final repository = SampleCommentRepository(now: testNow);
    final cat = sampleNeighborhood.cells[HexOffset.center]!.posts.firstWhere(
      (post) => post.caption == '편의점 앞 고양이 또 왔어요',
    );
    final first = (await _comments(repository, cat.id)).first;

    await repository.toggleLike(first.id);
    final liked = (await _comments(repository, cat.id)).first;
    await repository.toggleLike(first.id);
    final undone = (await _comments(repository, cat.id)).first;

    expect(liked.likes, first.likes + 1);
    expect(liked.likedByMe, isTrue);
    expect(undone.likes, first.likes);
    expect(undone.likedByMe, isFalse);
  });

  test('다른 사람의 댓글은 지워지지 않는다', () async {
    final repository = SampleCommentRepository(now: testNow);
    final cat = sampleNeighborhood.cells[HexOffset.center]!.posts.firstWhere(
      (post) => post.caption == '편의점 앞 고양이 또 왔어요',
    );
    final others = await _comments(repository, cat.id);

    await repository.delete(others.first.id);

    expect(await _comments(repository, cat.id), hasLength(others.length));
  });
}
