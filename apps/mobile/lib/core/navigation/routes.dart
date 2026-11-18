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
  static String person(String authorId, {String? videoId}) {
    final path = '/people/${Uri.encodeComponent(authorId)}';
    return videoId == null
        ? path
        : '$path?video=${Uri.encodeQueryComponent(videoId)}';
  }
}
