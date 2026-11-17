# mobile

모눈의 Flutter 모바일 앱이다. iOS와 Android를 지원한다.

무엇을 만드는지는 [`docs/`](../../docs/README.md)를 따른다.

## 현재 상태

앱의 뼈대만 있다.

- 하단 탭 네 개(지도, 이웃, 알림, 나)와 가운데 셔터
- 강조 색 프리셋과 "나" 탭의 강조 색 선택
- 지도, 이웃, 알림, 찍기 화면은 자리 표시만 있다

## 실행

```bash
flutter pub get
flutter run
```

## 검증

```bash
flutter analyze
flutter test
```

## 폴더

| 경로 | 내용 |
| --- | --- |
| `lib/app.dart` | 최상위 위젯. 강조 색 선택을 테마에 반영한다 |
| `lib/theme/` | 테마와 강조 색 프리셋 |
| `lib/shell/` | 하단 탭과 셔터를 가진 앱의 뼈대 |
| `lib/features/` | 화면. 기능별로 폴더를 나눈다 |
| `test/` | 위젯 테스트 |

## 앱 식별자

`com.monoon.monoon`이다. 스토어에 올리기 전까지는 바꿀 수 있다.
