import 'package:monoon/domain/repositories/seen_repository.dart';

/// 내가 본 영상을 앱을 실행하는 동안만 기억한다.
///
/// 어디에 얼마나 오래 기억할지는 `docs/constraints/open-questions.md`의 "본 영상 기억"에 있다.
class SampleSeenRepository implements SeenRepository {
  final Set<String> _ids = {};

  @override
  bool hasSeen(String videoId) => _ids.contains(videoId);

  @override
  void markSeen(String videoId) => _ids.add(videoId);
}
