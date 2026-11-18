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
}
