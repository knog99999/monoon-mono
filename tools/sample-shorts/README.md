# 예시 쇼츠 모으기

서버를 붙이기 전까지 앱에서 보여줄 예시 영상을 무료 스톡 영상 API에서 받아 만든다.
앱에 들어간 영상(`apps/mobile/assets/sample_videos/`)도 이것으로 받아 골랐다.

## 하는 일

1. 키워드로 검색해 세로(9:16 가까운) 영상만 남긴다. `--require-tag`를 주면 태그가 맞는 것만 남긴다.
2. 앞 5초를 720x1280으로 채워 자른다. 원본에 소리가 있으면 남긴다(`--mute`로 뺄 수 있다).
3. 첫 프레임을 썸네일로 저장하고, `manifest.json`에 촬영자와 원본 링크를 적는다.

결과는 `output/`에 생기고 커밋되지 않는다. 같은 명령을 다시 돌리면 받은 영상은 건너뛰고 이어서 받는다.

## 실행

ffmpeg가 있어야 한다. API 키는 환경변수로만 넘기고 파일에 적지 않는다.

```bash
PIXABAY_API_KEY=발급받은키 python3 tools/sample-shorts/collect.py --target 100
```

한국과 아시아 영상만 받을 때:

```bash
PIXABAY_API_KEY=발급받은키 python3 tools/sample-shorts/collect.py --target 300 \
  --require-tag 'korea|seoul|busan|jeju|japan|tokyo|taiwan|hong ?kong|thailand|vietnam|asia' \
  --queries korea seoul busan jeju japan tokyo taiwan "hong kong" thailand vietnam asia
```

받지 않고 조건에 맞는 개수만 보려면 `--dry-run`을 붙인다. 나머지 옵션은 `--help`에 있다.

## 제공처

| 제공처 | 키 | 비고 |
| --- | --- | --- |
| Pixabay (기본) | `PIXABAY_API_KEY`. 로그인하면 API 문서 페이지에 보인다 | 영상 검색에 방향 필터가 없어 받은 뒤 거른다. 검색 응답은 24시간 캐시한다(Pixabay 요구사항) |
| Pexels (`--provider pexels`) | `PEXELS_API_KEY` | 2026-11 기준 새 키 발급이 멈춰 있다 |

Pixabay 약관은 자동화된 대량 조회와 체계적인 대량 다운로드를 막는다. 그래서 영상 하나를 받을 때마다 쉬고, 필요한 만큼만 받는다.

## 알아둘 것

- 한국 태그가 붙은 세로 영상은 2026-11 기준 Pixabay에 20개 남짓뿐이다. 나머지는 아시아 영상으로 채웠다.
- Pixabay 원본은 대부분 소리가 없다.
