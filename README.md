# 모눈 (monoon) 모노레포

동네를 육각 칸으로 나눈 지도 위에 5초 영상이 24시간 동안 떠오르는 SNS.

앱, 백엔드, 공유 계약, 기획 문서를 한 저장소에서 관리한다.

## 시작 지점

| 경로 | 역할 | 상태 |
| --- | --- | --- |
| [`docs/`](./docs/README.md) | 제품 개념, 기능 명세, 화면 설계 | 첫 버전 기획 정리됨 |
| [`apps/`](./apps/README.md) | 실행되는 애플리케이션 (모바일 앱, 백엔드) | 모바일 앱 뼈대 있음 |
| [`packages/`](./packages/README.md) | 여러 앱이 함께 쓰는 계약과 도구 | 비어 있음 |

작업 규칙은 [`AGENTS.md`](./AGENTS.md)를 따른다.

## 브랜치

- `main`: 배포 기준
- `develop`: 개발 통합
- 작업 브랜치: `develop`에서 `<종류>/<작업>` 형식으로 만든다. 예: `feat/map-cells`, `chore/init-repo-structure`
