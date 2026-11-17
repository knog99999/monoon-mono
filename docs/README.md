# docs

제품이 어떻게 동작해야 하는지와, 그것을 어떤 구조로 만드는지를 정하는 문서를 둔다.
제품 동작이 바뀌면 여기 문서를 먼저 고치고 구현한다.

| 경로 | 담는 내용 |
| --- | --- |
| `domain/` | 핵심 개념과 용어. 칸, 영상, 이웃, 장소 태그 등 |
| `function-spec/` | 기능 명세. 화면별 동작과 규칙 |
| `ui-design/` | 화면 흐름과 디자인 원칙 |
| `architecture/` | 시스템 구성과 코드 구조 |
| `constraints/` | 제약과 아직 결정되지 않은 사항 |
| `references/` | 법규, 외부 서비스 등 참고 자료 |

## 읽는 순서

처음 보는 사람은 이 순서로 읽으면 된다.

1. [핵심 개념과 용어](./domain/concepts.md)
2. [기능 명세](./function-spec/README.md)
3. [화면 구성과 흐름](./ui-design/screens.md)
4. [디자인 원칙](./ui-design/principles.md)
5. [미결정 사항](./constraints/open-questions.md)

코드를 고치기 전에는 [아키텍처](./architecture/README.md)를 읽는다.

## 문서 목록

| 문서 | 내용 |
| --- | --- |
| [domain/concepts.md](./domain/concepts.md) | 용어, 칸, 24시간 규칙, 위치가 보이는 범위, 이웃 관계 |
| [function-spec/README.md](./function-spec/README.md) | 기능 명세 목록, PoC 범위, 뺀 것과 폐기한 방향 |
| [function-spec/map.md](./function-spec/map.md) | 지도 |
| [function-spec/posting.md](./function-spec/posting.md) | 영상 찍기와 올리기 |
| [function-spec/viewing.md](./function-spec/viewing.md) | 영상 보기, 좋아요, 댓글 |
| [function-spec/social.md](./function-spec/social.md) | 가입, 이웃, 프로필, 알림 |
| [function-spec/safety.md](./function-spec/safety.md) | 위치 보호, 신고와 차단, 남아 있는 위험 |
| [ui-design/principles.md](./ui-design/principles.md) | 디자인 원칙, 강조 색 |
| [ui-design/screens.md](./ui-design/screens.md) | 탭 구성과 화면 흐름 |
| [architecture/README.md](./architecture/README.md) | 시스템 구성, 기술 결정, 진행 순서 |
| [architecture/mobile.md](./architecture/mobile.md) | 모바일 앱의 레이어와 의존 규칙 |
| [architecture/server.md](./architecture/server.md) | Supabase의 쓰임, 서버가 지키는 규칙 |
| [constraints/open-questions.md](./constraints/open-questions.md) | 미결정 사항 |
| [references/legal.md](./references/legal.md) | 위치정보법 등 법규 메모 |
| [references/naming.md](./references/naming.md) | 서비스명 스토어·상표 조사 |
| [references/similar-services.md](./references/similar-services.md) | 참고한 서비스 |

## 작성 규칙

- 한 가지 내용은 한 곳에만 쓴다. 다른 문서에서는 링크로 가리킨다.
- 결정되지 않은 내용은 사실처럼 쓰지 않고 `constraints/`에 남긴다.
- 결론이 나면 `constraints/`에서 지우고 역할에 맞는 문서에 반영한다.
