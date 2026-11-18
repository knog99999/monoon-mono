/// 실행할 때 넘기는 환경 값.
///
/// 값은 `apps/mobile/.env.dev` 같은 환경 파일에 두고 `--dart-define-from-file`로 넘긴다.
/// 환경 파일은 커밋하지 않는다. 어떤 값이 필요한지는 `.env.example`에 있다.
/// 규칙의 정본은 `docs/architecture/README.md`의 "비밀값과 환경 값"이다.
abstract final class Env {
  /// 공공데이터포털 인증키(일반 인증키 Decoding). 장소 태그의 명소와 가게를 찾는 데 쓴다.
  ///
  /// 비어 있으면 예시 명소와 가게를 보여준다.
  static const publicDataServiceKey = String.fromEnvironment(
    'PUBLIC_DATA_SERVICE_KEY',
  );

  /// 네이버 클라우드 콘솔의 Maps 애플리케이션 Client ID. 칸 뒤의 지도 배경에 쓴다.
  ///
  /// 비어 있으면 단순하게 그린 배경을 보여준다.
  static const naverMapClientId = String.fromEnvironment('NAVER_MAP_CLIENT_ID');
}
