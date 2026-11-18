# apps

실행되는 애플리케이션을 둔다. 앱끼리는 서로 직접 참조하지 않는다.

| 경로 | 역할 | 상태 |
| --- | --- | --- |
| [`mobile/`](./mobile/README.md) | Flutter 모바일 앱 (iOS, Android) | PoC 기능이 예시 데이터로 동작한다. 서버는 아직 붙이지 않았다 |
| `supabase/` | Supabase 스키마와 서버 규칙 | 예정 (서버를 붙일 때) |
| `backend/` | API 서버 (Kotlin, Spring) | 예정 (PoC 이후) |

새 앱을 추가하면 이 표와 루트 `README.md`를 함께 갱신한다.
