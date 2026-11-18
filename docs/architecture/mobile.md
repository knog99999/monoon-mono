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
| 화면 이동 | go_router | 확정 |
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
    viewing/             영상 보기, 좋아요, 댓글
    social/              이웃 탭
    notifications/       알림 탭
    me/                  나 탭
  domain/              제품 규칙. Flutter를 모른다
    entities/            칸, 영상, 내가 있는 곳 같은 개념. 칸 격자 계산(`cell_grid.dart`)
    repositories/        저장소 계약 (무엇을 할 수 있는지만)
    usecases/            한 가지 일. 예: 영상 올리기, 재생 순서 정하기
    failures/            실패의 종류
  data/                외부 연동
    supabase/            Supabase를 부르는 코드
    device/              위치, 주소 변환
    public_data/         공공데이터포털을 부르는 코드 (장소 태그의 명소와 가게)
    sample/              서버 없이 쓰는 예시 데이터
    dto/                 서버와 주고받는 모양
    repositories/        저장소 계약의 구현
  core/                제품과 무관한 기반
    navigation/          경로 이름
    platform/            화면 방향 같은 기기 설정
    utils/
  designsystem/        테마, 강조 색, 아이콘, 여러 화면이 쓰는 위젯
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
| `designsystem` | 테마, 색, 아이콘, 제품 개념을 모르는 공용 위젯 | 서버 처리, 화면 상태 |

한 기능의 폴더는 필요한 것만 만든다.

```text
features/map/
  screens/       화면
  widgets/       이 기능 안에서 쓰는 위젯
  viewmodels/    상태와 그 변화
  models/        화면 상태, 화면에만 쓰는 모델
  providers/     이 기능이 필요로 하는 유스케이스 선언
```

카메라나 영상 재생처럼 위젯을 돌려주는 기기 장치는 그 기능 안에 장치 이름의 폴더를 두고 넣는다(`features/posting/recorder/`, `features/viewing/playback/`). 이유는 아래 "기기 기능"에 있다.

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
| 위치, 주소 변환 (`geolocator`, `geocoding`) | `data` |
| Riverpod | `app`, `features` |
| go_router | `app`, `features` |
| 카메라, 영상 재생, 네이버 지도 (`camera`, `video_player`, 지도 SDK) | `features`의 장치 폴더(`recorder/`, `playback/`, `backdrop/`) |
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
- 앱의 연결은 `app/di/app_overrides.dart`, 테스트의 연결은 `test/support/fake_overrides.dart` 한 곳에 모은다. `test/app/di/app_overrides_test.dart`가 기능이 선언한 provider를 둘 다 빠짐없이 연결하는지 본다. 새 provider를 선언하면 세 곳을 함께 고친다.
- Riverpod 3의 `Override`, `ProviderListenable` 같은 타입은 `package:flutter_riverpod/misc.dart`에 있다.

## 저장소와 유스케이스

지금 있는 저장소 계약이다. 모두 `domain/repositories`에 있고, 지금은 `data/sample`의 예시 구현을 쓴다.

| 계약 | 하는 일 | 지금 구현 | 서버를 붙이면 |
| --- | --- | --- | --- |
| `NeighborhoodRepository` | 내가 있는 곳을 가운데 둔 동네를 지켜본다. 칸 하나의 영상과 한 사람의 최근 영상을 찾는다. 내 영상을 올린다 | 예시 동네에 내가 올린 영상을 더한다. 예시 게시물은 앱에 넣은 예시 영상(`assets/sample_videos/`)을 가리킨다 | Supabase에서 칸별 영상을 받는다 |
| `LikeRepository` | 내가 누른 좋아요를 지켜보고, 누르거나 취소한다 | 앱을 실행하는 동안만 기억한다 | 서버에 저장한다 |
| `CommentRepository` | 영상의 댓글을 지켜보고, 달고, 지우고, 댓글 좋아요를 누른다 | 몇몇 예시 영상에 예시 댓글을 달아 두고, 앱을 실행하는 동안만 기억한다 | 서버에 저장한다 |
| `NotificationRepository` | 받은 알림을 지켜보고, 모두 읽은 것으로 친다 | 이웃 추가 알림과 핫한 칸 알림을 몇 개 두고, 내가 영상을 올리면 잠시 뒤 예시 사용자의 좋아요와 댓글 알림을 더한다(`SampleReactions`). 앱을 실행하는 동안만 기억한다 | 서버에 저장하고, 앱 밖 알림(푸시)을 보낸다 |
| `NeighborRepository` | 내 이웃 목록과 한 사람과의 이웃 상태(나, 아님, 이웃, 서로이웃)를 지켜본다. 이웃을 추가하고 뺀다 | 예시 사용자 한 명을 이웃으로 두고, 몇몇 예시 사용자는 나를 이웃으로 추가해 둔 것으로 친다. 앱을 실행하는 동안만 기억한다 | 서버에 저장한다 |
| `SeenRepository` | 내가 본 영상을 기억한다 | 앱을 실행하는 동안만 기억한다 | 미결정. 기기에 저장하는 방안이 유력하다 |
| `PlaceLocator` | 내가 있는 칸을 알아낸다 | 기기의 위치 | 그대로 |
| `PlaceRepository` | 칸 둘레에서 영상에 붙일 명소와 가게를 찾는다. 내 좌표가 아니라 칸의 가운데를 기준으로 찾는다 | 공공데이터포털 인증키가 있으면 관광정보 서비스(명소)와 상가정보(가게)(`PublicDataPlaceRepository`), 없으면 예시 명소와 가게 | 인증키를 숨기고 호출 한도를 아끼려고 서버 함수를 거쳐 부르고 기억해 둔다 |

- 지켜보는 메서드는 `Stream`을 돌려준다. 지켜보기 시작하면 지금 값을 먼저 내고, 바뀔 때마다 새 값을 낸다. 서버를 붙여도 화면 쪽은 바뀌지 않는다.
- 좋아요처럼 두 기능(지도, 영상 보기)이 함께 보는 상태는 저장소 하나가 들고, 각 기능이 자기 유스케이스로 지켜본다. 한 기능에서 누른 좋아요가 다른 기능에도 바로 보이지만, 두 기능은 서로를 모른다.
- 유스케이스는 `domain/usecases`에 있다. 재생 순서를 정하는 `OpenCell`처럼 규칙이 있는 것도, 저장소를 그대로 넘기기만 하는 것도 있다.
- 칸의 영상 화면은 칸의 구분값만 받아 `OpenCell`로 사람들과 순서를 정한다. 칸을 열 때마다 새로 정하므로, 그사이에 본 영상과 누른 좋아요가 순서에 반영된다.

## 기기 기능

기기 기능은 돌려주는 것에 따라 자리가 다르다.

| 종류 | 예 | 계약 | 구현 |
| --- | --- | --- | --- |
| 값을 돌려준다 | 내 위치, 주소 변환 | `domain/repositories` | `data/device` |
| 위젯을 돌려준다 | 카메라 미리보기, 영상 재생, 지도 배경 | 그 기능 안 | 그 기능 안 |

위젯을 돌려주는 장치는 `domain`에 둘 수 없다. `domain`은 Flutter를 모르기 때문이다.
그래서 지금의 `VideoRecorder`와 `VideoPlayback`은 각각 `features/posting`, `features/viewing` 안에 남고, 테스트에서 바꿔 끼울 수 있게 provider로 받는다.

위젯을 돌려주는 장치는 다음을 지킨다.

- 기기 SDK는 그 기능의 장치 폴더에서만 부른다. 찍기는 `posting/recorder/`, 영상 재생은 `viewing/playback/`, 지도 배경은 `map/backdrop/`이다. 화면(`screens/`)과 위젯(`widgets/`)은 SDK를 부르지 않고 provider로 받은 장치만 쓴다.
- SDK를 앱 시작 때 준비해야 하면(예: 네이버 지도의 인증) 준비하는 코드도 장치 폴더에 두고, `main.dart`가 `app/di`의 `prepareDevices()`로 부른다. 준비 결과(지도를 쓸 수 있는지)는 장치가 들고, 화면은 모른다.

영상이 어디 있는지는 `VideoPost`가 문자열로만 알려 준다. 내가 이 기기에서 찍은 영상은 파일 경로(`filePath`), 다른 사람의 영상은 주소(`videoUrl`)다. 주소는 `http`/`https`이고, 예시 영상은 `asset:assets/sample_videos/<파일>` 꼴로 앱에 넣은 파일을 가리킨다. 어떤 방법으로 열지는 재생 장치(`VideoPlayerPlayback`)가 주소의 앞부분을 보고 정한다.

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

- 경로 표와 가드는 `app/router`에만 둔다. 경로 이름은 `core/navigation`에 두고, 기능은 이름으로 다른 기능의 화면을 연다.
- 경로에는 구분값만 넘긴다(예: 칸의 구분값). 화면은 그 값으로 자기 데이터를 가져온다. 알림에서 바로 화면을 열 때도 같은 경로를 쓸 수 있다.
- 한 기능 안에서만 오가는 이동(찍기 → 설명 쓰기 → 다시 찍기)은 그 기능이 정한다.

| 경로 | 화면 | 기능 |
| --- | --- | --- |
| `/` | 하단 탭(지도, 이웃, 알림, 나) | `app` |
| `/cells/:cellId` | 칸의 영상. 칸을 누르면 열린다. `/`의 하위 경로라, 밖에서 바로 들어와도 아래에 하단 탭이 놓여 닫으면 지도로 돌아온다 | `viewing` |
| `/people/:authorId?video=&comments=1` | 한 사람의 최근 24시간 영상. 이웃 탭과 알림에서 열린다. `video`가 있으면 그 영상부터, `comments=1`이면 댓글 창을 열어 둔다 | `viewing` |

### 가드

| 가드 | 하는 일 | 방식 | 상태 |
| --- | --- | --- | --- |
| 위치 확인 | 내 칸을 알기 전에는 어떤 경로도 보여주지 않고 위치 확인 화면을 보여준다. 알고 나면 원래 가려던 경로를 그대로 연다 | 모든 경로 위에 씌운다(`MaterialApp.router`의 `builder`) | 기본안 |
| 로그인 | 로그인하지 않았으면 로그인 화면으로 보낸다 | 경로를 바꾼다(`redirect`) | 로그인을 붙일 때 |

위치 확인을 경로를 바꾸는 방식으로 하지 않은 이유는, 알림처럼 밖에서 특정 화면으로 들어왔을 때 가려던 곳을 잃지 않기 위해서다.
앱으로 돌아올 때 위치를 다시 확인하는 일도 이 가드가 한다.
서버를 붙이기 전의 예시 저장소는 내 둘레의 칸만 알아서, 가드가 확인한 위치를 예시 저장소에도 알려 준다(`app/di`의 `tellingSample`). 서버를 붙이면 칸 번호만으로 칸을 찾으므로 없앤다.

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

- `lib/` 안의 import는 모두 `package:monoon/...`으로 쓴다. 상대 경로는 쓰지 않는다. 정적 검사(`always_use_package_imports`)도 같은 것을 본다.
- `lib/` 바로 아래에는 `main.dart`만 둔다. 레이어 폴더 밖의 파일은 위반이다.
- 검사가 실제로 잡아내는지는 같은 파일의 "검사가 잡아내는 것" 테스트가 확인한다.
- 옮기는 동안 남는 위반은 테스트 안의 "알려진 위반" 목록에 적는다. 목록에 없는 위반이 생기면 실패한다.
- 목록에 있는데 더는 위반이 아닌 항목이 있어도 실패한다. 그래서 목록은 줄어들기만 한다.
- 옮기기가 끝나면 목록은 비어 있어야 한다.

## 옮기는 순서

동작은 바꾸지 않는다. 각 단계가 끝날 때마다 테스트와 정적 검사가 통과해야 한다.

### 1단계: 폴더 (끝남)

파일을 레이어 폴더로 옮기고, 엔티티를 `domain`으로 나누고, import 검사를 넣었다.
아직 제자리가 아닌 것은 아래와 같다.

| 지금 있는 곳 | 갈 자리 | 언제 |
| --- | --- | --- |
| `domain/entities/`의 재생 순서와 뜨거운 정도 계산 | `domain/usecases/` | 정하지 않음. 지금은 `OpenCell`이 불러 쓴다 |
| `domain/failures/locate_failure.dart`의 `LocateException` | `Failure`의 한 종류 | 서버를 붙여 실패의 종류가 늘 때 |

"알려진 위반"은 2-3에서 모두 없앴다. 목록은 비어 있고, 새로 더하지 않는다.

### 2단계: 주입과 계약

PR을 셋으로 나눈다. 앞의 것이 끝나야 다음으로 간다.

| 순서 | 내용 | 상태 |
| --- | --- | --- |
| 2-1 | 주입. 1번 | 끝남 |
| 2-2 | 저장소 계약과 상태. 2번, 3번 | 끝남 |
| 2-3 | 화면 이동. 4번, 5번 | 끝남 |

1. Riverpod을 넣고, 생성자와 `VideoPlaybackScope`로 넘기던 기기 장치(카메라, 찍은 영상 미리보기, 영상 재생, 위치)를 provider로 바꾼다. 앱은 `app/di`에서 실제 장치를, 테스트는 가짜를 끼운다.
2. 저장소 계약과 유스케이스를 만들고, 예시 데이터를 그 구현(`data/sample`)으로 만든다. `NeighborhoodStore`를 나누고, 앱 전체가 함께 보는 상태인 `LikeScope`와 `SeenScope`도 저장소로 옮긴다.
3. 화면의 상태를 ViewModel로 옮긴다. 저장소에서 오는 상태(동네, 내 좋아요)는 기능의 `viewmodels/`에 provider로 둔다. 화면 안에서만 쓰는 상태(녹화 단계, 재생 위치, 진행 막대)는 지금처럼 위젯에 둔다(기본안).
4. go_router를 넣고, 위치 확인을 가드로 바꾼다. 찍고 올리는 흐름을 `features/posting`으로 옮긴다. 위치 확인은 경로를 바꾸지 않고 모든 경로 위에 씌우는 방식으로 했다("화면 이동"의 "가드").
5. "알려진 위반" 목록을 비운다.

2단계가 끝나면 서버를 붙이는 일은 `data/supabase`에 구현을 더하고 `app/di`에서 바꿔 끼우는 일이 된다.
서버에 연결한 기능의 예시 구현은 `test/`로 옮겨, 출시되는 앱에 예시 데이터가 남지 않게 한다.
