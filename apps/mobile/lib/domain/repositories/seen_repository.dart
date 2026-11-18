/// 내가 본 영상을 기억한다.
///
/// 재생 순서를 정할 때 아직 안 본 영상이 있는 사람을 먼저 보여주려고 쓴다.
/// 칸을 누르면 목록 없이 바로 재생하므로, 본 기록은 기다리지 않고 바로 읽을 수 있어야 한다.
abstract class SeenRepository {
  bool hasSeen(String videoId);

  /// 영상을 본 것으로 기록한다.
  void markSeen(String videoId);
}
