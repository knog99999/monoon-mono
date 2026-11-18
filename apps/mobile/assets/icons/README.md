# 아이콘

앱에서 쓰는 아이콘이다. 코드에서는 `lib/designsystem/icons/monoon_icon.dart`의 `MonoonIcons`와 `MonoonIcon`으로 쓴다.
모양을 고르는 규칙은 [디자인 원칙](../../../../docs/ui-design/principles.md)의 "아이콘"에 있다.

## 출처와 라이선스

| 항목 | 내용 |
| --- | --- |
| 세트 | Free Icon Pack 1800+ icons |
| 만든 사람 | Leonid Tsvetkov |
| 받은 곳 | [Figma 커뮤니티](https://www.figma.com/community/file/886554014393250663/free-icon-pack-1800-icons) |
| 라이선스 | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |

CC BY 4.0은 출처를 밝히고 고친 내용을 알리면 상업적으로도 쓸 수 있다.
앱 안의 출처 표시는 `lib/designsystem/icons/icon_license.dart`가 라이선스 목록에 올린다.

## 가져온 것

세트의 기본 스타일(선 2px)에서 가져왔다. 선택된 상태를 나타내는 `heart_fill`, `play_fill`만 채운 스타일이다.

| 파일 | 세트의 이름 |
| --- | --- |
| `add.svg` | Add (선 2px인 것) |
| `bell.svg` | Bell |
| `camera_switch.svg` | Refresh_2 |
| `chat.svg` | Chat |
| `check.svg` | Done |
| `chevron_left.svg` | Expand_left |
| `close.svg` | Close_round |
| `flag.svg` | Flag |
| `group.svg` | Group |
| `heart.svg` | Favorite |
| `heart_fill.svg` | Favorite_fill |
| `lock.svg` | Lock |
| `map.svg` | Map |
| `more.svg` | Meatballs_menu |
| `pin.svg` | Pin |
| `play_fill.svg` | Play_fill |
| `search.svg` | Search |
| `send.svg` | Send |
| `sound_off.svg` | sound_mute |
| `sound_on.svg` | sound_max |
| `time.svg` | Time |
| `trash.svg` | Trash |
| `user.svg` | User |
| `user_add.svg` | User_add |

## 고친 것

- 모든 파일의 색을 `#000` 한 가지로 맞췄다. 색은 앱에서 입힌다.
- `heart_fill.svg`: 왼쪽 모서리가 패여 보여서, `heart.svg`의 선을 그대로 쓰고 안을 채웠다.

## 새로 그린 것

세트에 없어서 같은 굵기로 그렸다.

| 파일 | 내용 |
| --- | --- |
| `hexagon.svg` | 칸. 꼭짓점이 위아래를 향하는 육각형 |
| `pin_off.svg` | 위치를 알 수 없음. `pin.svg`에 사선을 긋고 사선 둘레를 비웠다 |

## 아이콘을 더할 때

1. 세트의 기본 스타일(이름 뒤에 아무것도 붙지 않은 것)에서 고른다. 세트에는 이름이 같고 굵기가 다른 파일이 섞여 있으므로 `stroke-width="2"`인지 확인한다.
2. 색을 `#000`으로 바꾸고, 쓰임을 나타내는 이름으로 이 폴더에 넣는다. 마스크, 그라디언트, 투명도가 들어간 파일은 쓰지 않는다.
3. `MonoonIcons`에 값을 더한다.
4. 위의 표에 적는다.

`test/designsystem/icons/monoon_icon_test.dart`가 파일과 `MonoonIcons`가 서로 맞는지, 색이 한 가지인지 검사한다.
