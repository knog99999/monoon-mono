# 모바일 앱 구조

`apps/mobile`의 코드를 어디에 두고, 무엇이 무엇을 부를 수 있는지 정한다.
시스템 전체 구성은 [README.md](./README.md), 서버 쪽은 [server.md](./server.md)에 있다.

## 결정

| 항목 | 내용 | 상태 |
| --- | --- | --- |
| 구조 | 클린 아키텍처. 화면(features), 제품 규칙(domain), 외부 연동(data)을 나눈다 | 확정 |
| 나누는 단위 | 패키지는 지금처럼 하나로 두고, `lib/` 아래를 레이어 폴더로 나눈다 | 확정 |
| 규칙을 지키는 방법 | import를 검사하는 테스트. 어기면 테스트가 실패한다 | 확정 |
| 상태 관리와 주입 | Riverpod. 코드 생성은 쓰지 않는다 | 확정 |
| 화면 이동 | go_router | 기본안 |
| 유스케이스 | 화면 쪽은 저장소를 직접 부르지 않고 유스케이스만 부른다 | 기본안 |
| 실패 전달 | 저장소와 유스케이스는 실패를 정해진 종류(`Failure`)로 던진다 | 기본안 |

패키지를 나누지 않는 이유는 앱이 하나이고 코드가 아직 작기 때문이다.
앱이 둘로 늘거나 빌드가 느려지면 레이어 폴더를 그대로 패키지로 올린다. 폴더 경계가 패키지 경계와 같아서 옮기기만 하면 된다.

## 폴더

```text
lib/
  main.dart
  app/                 앱을 시작하고 조립한다
    app.dart             최상위 위젯
    di/                  실제 구현을 만들어 연결한다
    router/              경로 표, 로그인과 위치 확인 가드
    shell/               하단 탭과 셔터
    env.dart             환경 값
  features/            화면
    auth/                로그인 (서버를 붙일 때)
    location/            내 칸 찾기, 위치를 알 수 없을 때의 안내
    map/                 지도 탭
    posting/             찍기와 올리기
    viewing/             영상 보기, 좋아요
    me/                  나 탭
  domain/              제품 규칙. Flutter를 모른다
    entities/            칸, 영상, 내가 있는 곳 같은 개념
    repositories/        저장소 계약 (무엇을 할 수 있는지만)
    usecases/            한 가지 일. 예: 영상 올리기, 재생 순서 정하기
    failures/            실패의 종류
  data/                외부 연동
    supabase/            Supabase를 부르는 코드
    device/              위치, 칸 계산, 주소 변환
    sample/              서버 없이 쓰는 예시 데이터
    dto/                 서버와 주고받는 모양
    repositories/        저장소 계약의 구현
  core/                제품과 무관한 기반
    navigation/          경로 이름
    platform/            화면 방향 같은 기기 설정
    utils/
  designsystem/        테마, 강조 색, 여러 화면이 쓰는 위젯
test/                  lib/와 같은 모양
  architecture_test.dart
```

기능 이름은 [기능 명세](../function-spec/README.md)의 문서 이름을 따른다. 그래서 지금의 `video`는 `viewing`, `post`는 `posting`이 된다.

### 레이어의 책임

| 레이어 | 두는 것 | 두지 않는 것 |
| --- | --- | --- |
| `app` | 시작, 조립, 경로 표, 가드, 탭 뼈대 | 기능의 규칙, 서버 응답 해석 |
| `features` | 화면, 위젯, ViewModel, 화면 상태 | 서버 호출, DTO, 저장소 구현, 경로 표 |
| `domain` | 엔티티, 저장소 계약, 유스케이스, 실패의 종류 | 위젯, Riverpod, JSON, 서버나 기기 SDK |
| `data` | 서버와 기기를 부르는 코드, DTO, 변환, 저장소 구현, 오류 변환 | 위젯, 화면 상태 |
| `core` | 여러 레이어가 쓰는, 제품과 무관한 코드 | 칸, 영상 같은 제품 개념 |
| `designsystem` | 테마, 색, 제품 개념을 모르는 공용 위젯 | 서버 처리, 화면 상태 |

한 기능의 폴더는 필요한 것만 만든다.

```text
features/map/
  screens/       화면
  widgets/       이 기능 안에서 쓰는 위젯
  viewmodels/    상태와 그 변화
  models/        화면 상태, 화면에만 쓰는 모델
  providers/     이 기능이 필요로 하는 유스케이스 선언
```

## 의존 방향

```text
app ──▶ features ──▶ domain ◀── data
            │                     │
            ├──▶ designsystem     │
            └──▶ core ◀───────────┘
```

| 레이어 | 부를 수 있는 것 |
| --- | --- |
| `app` | 전부 |
| `features/<기능>` | 자기 기능, `domain`, `core`, `designsystem` |
| `domain` | 없음. Dart 기본 라이브러리와 `meta`만 쓴다 |
| `data` | `domain`, `core` |
| `core` | 없음 |
| `designsystem` | `core` |

금지하는 것:

- 화면이 서버 코드를 부르는 것: `features → data`
- 기능이 다른 기능을 부르는 것: `features/map → features/viewing`
- 아래 레이어가 위를 부르는 것: `features → app`, `data → features`
- `domain`이 Flutter, Riverpod, Supabase, 기기 SDK를 쓰는 것

### 바깥 패키지

| 패키지 | 쓸 수 있는 곳 |
| --- | --- |
| Supabase | `data`, `app`(초기화만) |
| 위치, 칸 계산, 주소 변환 (`geolocator`, `h3_flutter`, `geocoding`) | `data` |
| Riverpod | `app`, `features` |
| go_router | `app`, `features` |
| 카메라, 영상 재생, 네이버 지도 (`camera`, `video_player`, 지도 SDK) | `features` |
| Flutter 위젯 | `app`, `features`, `designsystem`, `core` |

### 레이어 사이에서 겹치는 것을 두는 자리

- **두 기능이 함께 보는 상태**(예: 좋아요는 지도와 영상 화면이 함께 본다): 저장소가 들고, 각 기능이 유스케이스로 받아 본다. 한 기능이 다른 기능의 ViewModel을 읽지 않는다.
- **두 기능이 함께 쓰는 위젯**: 제품 개념을 모르면 `designsystem`으로 올린다. 제품 개념을 알면 각 기능에 따로 둔다. 같은 위젯이 세 번째로 필요해지면 그때 자리를 정한다.
- **한 기능에서 다른 기능의 화면 열기**: 경로 이름으로 연다. 경로 이름은 `core/navigation`에, 어느 화면이 열리는지는 `app/router`에 있다.
- **앱 전체에 걸친 화면 설정**(강조 색): `app`이 들고, 화면에는 값과 콜백으로 넘긴다.

## 요청 하나가 지나가는 길

"칸을 눌러 그 칸의 영상을 본다"를 예로 든다.

```text
영상 화면 (features/viewing/screens)
  └▶ ViewModel (features/viewing/viewmodels)     불러오는 중 / 영상 목록 / 실패
       └▶ 유스케이스 (domain/usecases)            칸의 영상을 가져와 재생 순서를 정한다
            └▶ 저장소 계약 (domain/repositories)   "이 칸의 24시간 영상을 달라"
                 ▲
                 └ 저장소 구현 (data/repositories)  DTO를 엔티티로, 오류를 Failure로 바꾼다
                      └▶ data/supabase             Supabase를 부른다
```

- **화면**은 입력을 받고 그린다. 판단하지 않는다.
- **ViewModel**은 유스케이스를 부르고 화면 상태를 바꾼다. 불러오는 중과 실패를 표현한다.
- **유스케이스**는 제품 규칙을 담는다. 재생 순서, 뜨거운 정도 계산, 영상 길이 제한이 여기에 온다.
- **저장소 구현**은 바깥의 모양(DTO, SDK의 오류)이 안으로 새지 않게 막는다.

저장소를 그대로 넘기기만 하는 유스케이스도 만든다. 화면 쪽이 부르는 곳을 한 가지로 맞추기 위해서다.

## 주입

기능은 자기가 필요한 유스케이스를 선언만 하고, `app`이 실제 구현을 연결한다.

```dart
// features/viewing/providers/viewing_usecases.dart
final loadCellStoriesProvider = Provider<LoadCellStories>(
  (ref) => throw UnimplementedError('app/di에서 연결해야 한다'),
);

// app/di/viewing_di.dart
loadCellStoriesProvider.overrideWith(
  (ref) => LoadCellStories(ref.watch(videoRepositoryProvider)),
),
```

- 연결을 빠뜨리면 그 기능을 여는 순간 실패한다. 앱을 띄워 보는 테스트가 이것을 잡는다.
- `domain`에는 provider를 두지 않는다. 유스케이스와 저장소 구현은 생성자로 필요한 것을 받는다.
- 두 기능이 같은 유스케이스를 쓰면 각자 선언하고, `app`이 같은 구현을 양쪽에 연결한다.
- 테스트는 같은 방법으로 가짜를 끼운다. 지금의 `FakeLocator`, `FakeRecorder`, `FakePlaybacks`가 그대로 이 자리에 들어간다.

## 기기 기능

기기 기능은 돌려주는 것에 따라 자리가 다르다.

| 종류 | 예 | 계약 | 구현 |
| --- | --- | --- | --- |
| 값을 돌려준다 | 내 위치, 칸 계산, 주소 변환 | `domain/repositories` | `data/device` |
| 위젯을 돌려준다 | 카메라 미리보기, 영상 재생, 지도 배경 | 그 기능 안 | 그 기능 안 |

위젯을 돌려주는 장치는 `domain`에 둘 수 없다. `domain`은 Flutter를 모르기 때문이다.
그래서 지금의 `VideoRecorder`와 `VideoPlayback`은 각각 `features/posting`, `features/viewing` 안에 남고, 테스트에서 바꿔 끼울 수 있게 provider로 받는다.

## 실패

```text
Supabase나 기기의 오류
  └▶ data가 Failure로 바꾼다      연결 안 됨, 로그인 필요, 허용되지 않음, 없음, 그 밖
       └▶ ViewModel이 화면 상태로 바꾼다
            └▶ 화면이 문구와 할 일을 보여준다
```

- `Failure`는 `domain/failures`에 있고, 종류를 빠짐없이 다루도록 `sealed class`로 만든다.
- 화면 쪽은 서버의 상태 코드나 오류 문구를 직접 읽지 않는다.
- 사용자에게 보여줄 문구는 `features`가 정한다. `data`와 `domain`은 문구를 만들지 않는다.
- 지금의 `LocateException`(위치를 알 수 없는 네 가지 이유)이 이 모양의 첫 예다.

## 화면 이동

- 경로 표와 가드는 `app/router`에만 둔다.
- 가드는 두 가지다. 로그인하지 않았으면 로그인 화면으로, 내 칸을 아직 모르면 위치 확인 화면으로 보낸다.
- 경로에는 구분값만 넘긴다(예: 칸의 구분값). 화면은 그 값으로 자기 데이터를 가져온다. 알림에서 바로 화면을 열 때도 같은 경로를 쓸 수 있다.
- 한 기능 안에서만 오가는 이동(찍기 → 설명 쓰기 → 다시 찍기)은 그 기능이 정한다.

## 환경 값

`app/env.dart`가 실행할 때 받은 값을 읽는다. 다른 레이어는 환경 값을 직접 읽지 않고 `app`에게서 받는다.
값을 두는 곳은 [README.md](./README.md)의 "비밀값과 환경 값"에 있다.

## 테스트

| 대상 | 확인하는 것 | 방법 |
| --- | --- | --- |
| `domain` | 유스케이스의 성공과 실패, 규칙 계산 | 가짜 저장소를 넣은 단위 테스트 |
| `data` | DTO 변환, 오류가 `Failure`로 바뀌는지 | 가짜 응답을 넣은 단위 테스트 |
| `features` | ViewModel의 상태 변화, 화면의 표시와 입력 | 가짜 유스케이스를 끼운 위젯 테스트 |
| `app` | 모든 연결이 되어 있는지, 가드가 맞는 화면으로 보내는지 | 앱을 띄워 보는 테스트 |
| 구조 | 의존 규칙 | `test/architecture_test.dart` |

- `flutter test`는 서버와 기기 기능 없이 돌아간다. 실제 Supabase를 부르는 테스트는 여기에 넣지 않는다.
- 지금 있는 테스트는 옮기는 동안 계속 통과해야 한다. 옮기면서 지우지 않는다.

### import 검사

`test/architecture_test.dart`는 `lib/`의 모든 파일에서 import를 읽어 위의 두 표(레이어, 바깥 패키지)와 맞는지 본다.

- 레이어를 넘는 import는 `package:monoon/...`으로 쓴다. 상대 경로는 같은 폴더 안에서만 쓴다.
- 옮기는 동안 남는 위반은 테스트 안의 "알려진 위반" 목록에 적는다. 목록에 없는 위반이 생기면 실패한다.
- 목록에 있는데 더는 위반이 아닌 항목이 있어도 실패한다. 그래서 목록은 줄어들기만 한다.
- 옮기기가 끝나면 목록은 비어 있어야 한다.

## 지금 코드가 갈 자리

| 지금 | 갈 자리 | 비고 |
| --- | --- | --- |
| `app.dart` | `app/app.dart` | |
| `shell/` | `app/shell/` | 찍고 올리는 흐름은 `features/posting`으로 옮긴다 |
| `theme/` | `designsystem/theme/` | |
| `platform/orientation.dart` | `core/platform/` | |
| `features/placeholder_page.dart` | `app/shell/` | 탭의 자리 표시 |
| `features/video/model/video_post.dart`, `story.dart` | `domain/entities/` | 재생 순서와 뜨거운 정도 계산은 `domain/usecases/`로. 시간 표시 문구는 `core/utils/`로 |
| `features/map/model/map_cell.dart` | `domain/entities/` | |
| `features/map/widgets/hex_geometry.dart` | 칸의 자리(`HexOffset`)는 `domain/entities/`, 그리는 계산은 `features/map/widgets/` | 엔티티가 위젯 코드를 부르지 않게 둘로 나눈다 |
| `features/location/my_place.dart` | `domain/entities/`, `domain/repositories/`, `domain/failures/` | |
| `features/location/device_place_locator.dart` | `data/device/` | |
| `features/location/location_gate.dart` | `features/location/` | 화면과 ViewModel로 나눈다 |
| `features/map/neighborhood_store.dart` | `domain/repositories/`(계약), `data/sample/`(구현), `features/map/viewmodels/` | 셋으로 나눈다 |
| `features/map/data/sample_neighborhood.dart` | `data/sample/` | |
| `features/video/like_controller.dart` | `domain/repositories/`, `domain/usecases/`, `data/sample/` | `LikeScope`는 provider가 된다 |
| `features/video/seen_videos.dart` | `domain/repositories/`, `data/` | `SeenScope`는 provider가 된다 |
| `features/video/` 나머지 | `features/viewing/` | `VideoPlaybackScope`는 provider가 된다 |
| `features/post/` | `features/posting/` | 영상 길이 제한(5초, 1초)은 `domain/`으로 |
| `features/map/` 나머지 | `features/map/` | |
| `features/me/` | `features/me/` | |

## 옮기는 순서

동작은 바꾸지 않는다. 각 단계가 끝날 때마다 테스트와 정적 검사가 통과해야 한다.

### 1단계: 폴더

1. 파일을 새 폴더로 옮기고 이름을 맞춘다(`video` → `viewing`, `post` → `posting`). 엔티티는 `domain/entities`로 옮긴다.
2. 레이어를 넘는 import를 `package:monoon/...`으로 바꾼다.
3. `test/architecture_test.dart`를 넣는다. 이때 남는 위반(지도가 영상 화면을 직접 여는 것 등)은 "알려진 위반"에 적는다.
4. `apps/mobile/README.md`의 폴더 표를 고치고, 이 문서를 가리키는 `apps/mobile/AGENTS.md`를 만든다.

### 2단계: 주입과 계약

1. Riverpod을 넣고, 지금의 `LikeScope`, `SeenScope`, `VideoPlaybackScope`와 생성자로 넘기던 장치를 provider로 바꾼다.
2. 저장소 계약과 유스케이스를 만들고, 예시 데이터를 그 구현(`data/sample`)으로 만든다. `NeighborhoodStore`를 나눈다.
3. 화면의 상태를 ViewModel로 옮긴다.
4. go_router를 넣고, 위치 확인을 가드로 바꾼다. 찍고 올리는 흐름을 `features/posting`으로 옮긴다.
5. "알려진 위반" 목록을 비운다.

2단계가 끝나면 서버를 붙이는 일은 `data/supabase`에 구현을 더하고 `app/di`에서 바꿔 끼우는 일이 된다.
서버에 연결한 기능의 예시 구현은 `test/`로 옮겨, 출시되는 앱에 예시 데이터가 남지 않게 한다.
