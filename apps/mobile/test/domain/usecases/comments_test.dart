import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/data/sample/sample_comment_repository.dart';
import 'package:monoon/domain/entities/comment.dart';
import 'package:monoon/domain/usecases/comments.dart';

void main() {
  test('댓글의 앞뒤 공백을 지우고 단다', () async {
    final repository = SampleCommentRepository(seed: false);

    final comment = await AddComment(repository)(
      videoId: 'v',
      text: '  좋아요  \n',
    );

    expect(comment!.text, '좋아요');
    expect((await repository.watch('v').first).single.text, '좋아요');
  });

  test('공백만 있으면 달지 않는다', () async {
    final repository = SampleCommentRepository(seed: false);

    final comment = await AddComment(repository)(videoId: 'v', text: '  \n ');

    expect(comment, isNull);
    expect(await repository.watch('v').first, isEmpty);
  });

  test('내 댓글만 지우고, 내 댓글이 아니면 지우지 않는다', () async {
    final repository = SampleCommentRepository(seed: false);
    final mine = await repository.add(videoId: 'v', text: '내 댓글');
    final kept = await repository.add(videoId: 'v', text: '남길 댓글');

    // 다른 사람의 댓글로 보이는 것은 지우지 않는다.
    final notMine = Comment(
      id: kept.id,
      videoId: kept.videoId,
      authorId: 'someone',
      author: '남',
      text: kept.text,
      postedAt: kept.postedAt,
      likes: 0,
      likedByMe: false,
      mine: false,
    );
    await DeleteComment(repository)(notMine);
    await DeleteComment(repository)(mine);

    expect((await repository.watch('v').first).map((c) => c.text), ['남길 댓글']);
  });
}
