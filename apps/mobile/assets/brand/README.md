# 로고

모눈의 로고 파일이다. 쓰는 곳은 [디자인 원칙](../../../../docs/ui-design/principles.md)의 "로고"에 있다.

| 파일 | 내용 | 쓰는 곳 |
| --- | --- | --- |
| `wordmark.svg` | 워드마크 | 앱을 여는 화면, 지도 화면 왼쪽 위 |
| `symbol.svg` | 심볼 | 아직 쓰지 않음 (앱 아이콘 후보) |

- 검은 단색 벡터다. 앱에서는 `MonoonWordmark`가 글자색으로 칠해 그린다.
- 기기가 앱을 띄우는 동안의 화면(Android `res/drawable/splash_wordmark.xml`, iOS `LaunchImage`)은 `wordmark.svg`에서 만든다. 파일을 바꾸면 그쪽도 다시 만든다.
