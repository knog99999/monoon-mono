/// 앱의 경로 이름. 기능은 다른 기능의 화면을 이 이름으로 연다.
///
/// 어느 경로에 어떤 화면이 붙는지는 `app/router`가 정한다.
/// 경로 표의 정본은 `docs/architecture/mobile.md`의 "화면 이동"이다.
abstract final class Routes {
  /// 하단 탭.
  static const home = '/';

  /// 칸의 영상. `:cellId`에 칸의 구분값이 들어간다.
  static const cellPattern = '/$cellChild';

  /// 하단 탭 아래에 붙는 칸의 영상 경로.
  static const cellChild = 'cells/:cellId';

  /// 칸의 구분값으로 들어갈 칸의 영상 경로.
  static String cell(String cellId) => '/cells/${Uri.encodeComponent(cellId)}';

  /// 한 사람의 최근 24시간 영상. `:authorId`에 사람의 구분값이 들어간다.
  static const personPattern = '/$personChild';

  /// 하단 탭 아래에 붙는 한 사람의 영상 경로.
  static const personChild = 'people/:authorId';

  /// [authorId]의 영상 경로. [videoId]가 있으면 그 영상부터 보여준다.
  ///
  /// [showComments]가 참이면 처음 보여주는 영상의 댓글 창을 열어 둔다.
  static String person(
    String authorId, {
    String? videoId,
    bool showComments = false,
  }) {
    final path = '/people/${Uri.encodeComponent(authorId)}';
    final query = [
      if (videoId != null) 'video=${Uri.encodeQueryComponent(videoId)}',
      if (showComments) 'comments=1',
    ];
    return query.isEmpty ? path : '$path?${query.join('&')}';
  }
}
